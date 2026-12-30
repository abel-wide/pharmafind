"""Real Email Verification OTP Server for PharmaFind.

Uses Python standard library only (http.server, smtplib, email.message, secrets).
Configure SMTP_USER and SMTP_PASS in backend/.env or environment variables.
"""

from __future__ import annotations

import json
import os
import re
import secrets
import smtplib
import time
from email.message import EmailMessage
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

EMAIL_REGEX = re.compile(r"^[\w.\-]+@([\w\-]+\.)+[\w\-]{2,}$")
OTP_TTL_SECONDS = 600  # 10 minutes
_PENDING_CODES: dict[str, tuple[str, float]] = {}


def _load_env_file() -> None:
    env_path = Path(__file__).resolve().parent / ".env"
    if not env_path.exists():
        return
    for raw_line in env_path.read_text(encoding="utf-8").splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        os.environ.setdefault(key.strip(), value.strip().strip('"').strip("'"))


def _send_otp_email(recipient: str, name: str, code: str) -> None:
    smtp_host = os.environ.get("SMTP_HOST", "smtp.gmail.com")
    smtp_port = int(os.environ.get("SMTP_PORT", "587"))
    smtp_user = os.environ.get("SMTP_USER", "").strip()
    smtp_pass = os.environ.get("SMTP_PASS", "").strip()
    from_email = os.environ.get("SMTP_FROM", smtp_user).strip()

    if not smtp_user or not smtp_pass:
        raise RuntimeError(
            "SMTP_USER and SMTP_PASS are not configured. "
            "Copy backend/.env.example to backend/.env and set your Gmail App Password."
        )

    msg = EmailMessage()
    msg["Subject"] = "PharmaFind - Your Email Verification Code"
    msg["From"] = f"PharmaFind Verification <{from_email}>"
    msg["To"] = recipient

    safe_name = name.strip() or "Customer"
    msg.set_content(
        f"Hello {safe_name},\n\n"
        f"Your PharmaFind 6-digit email verification code is: {code}\n\n"
        "This code expires in 10 minutes.\n"
        "If you did not request this, please ignore this email.\n"
    )
    msg.add_alternative(
        f"""<!DOCTYPE html>
<html>
  <body style="font-family: Arial, sans-serif; color: #0f172a; line-height: 1.5;">
    <div style="max-width: 480px; margin: 0 auto; padding: 24px; border: 1px solid #e2e8f0; border-radius: 12px;">
      <h2 style="color: #0f766e; margin-top: 0;">PharmaFind Email Verification</h2>
      <p>Hello <strong>{safe_name}</strong>,</p>
      <p>Use the 6-digit code below to verify your email address and complete registration:</p>
      <div style="font-size: 28px; font-weight: bold; letter-spacing: 6px; color: #0f766e; background: #f0fdfa; padding: 14px 20px; border-radius: 8px; text-align: center; margin: 20px 0;">
        {code}
      </div>
      <p style="font-size: 13px; color: #64748b;">This code expires in 10 minutes.</p>
    </div>
  </body>
</html>""",
        subtype="html",
    )

    with smtplib.SMTP(smtp_host, smtp_port, timeout=20) as server:
        server.ehlo()
        server.starttls()
        server.ehlo()
        server.login(smtp_user, smtp_pass)
        server.send_message(msg)


class VerificationHandler(BaseHTTPRequestHandler):
    def _send_json(self, status_code: int, payload: dict[str, object]) -> None:
        body = json.dumps(payload).encode("utf-8")
        self.send_response(status_code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Methods", "POST, GET, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type")
        self.end_headers()
        self.wfile.write(body)

    def do_OPTIONS(self) -> None:  # noqa: N802
        self._send_json(200, {"ok": True})

    def do_GET(self) -> None:  # noqa: N802
        if self.path == "/health":
            configured = bool(
                os.environ.get("SMTP_USER", "").strip()
                and os.environ.get("SMTP_PASS", "").strip()
            )
            self._send_json(200, {"status": "ok", "smtpConfigured": configured})
            return
        self._send_json(404, {"error": "Not found"})

    def do_POST(self) -> None:  # noqa: N802
        length = int(self.headers.get("Content-Length", "0"))
        try:
            data = json.loads(self.rfile.read(length).decode("utf-8") or "{}")
        except json.JSONDecodeError:
            self._send_json(400, {"error": "Invalid JSON body"})
            return

        email = str(data.get("email", "")).strip().lower()
        if not EMAIL_REGEX.match(email):
            self._send_json(400, {"error": "Invalid email address"})
            return

        if self.path == "/api/send-verification-code":
            name = str(data.get("name", "")).strip()
            code = f"{secrets.randbelow(900000) + 100000}"
            try:
                _send_otp_email(email, name, code)
            except RuntimeError as exc:
                self._send_json(503, {"error": str(exc)})
                return
            except Exception as exc:  # noqa: BLE001
                self._send_json(502, {"error": f"Failed to send email: {exc}"})
                return

            _PENDING_CODES[email] = (code, time.time() + OTP_TTL_SECONDS)
            self._send_json(
                200,
                {
                    "sent": True,
                    "message": f"Verification code sent to {email}",
                    "expiresInSeconds": OTP_TTL_SECONDS,
                },
            )
            return

        if self.path == "/api/verify-code":
            entered = str(data.get("code", "")).strip()
            record = _PENDING_CODES.get(email)
            if record is None:
                self._send_json(
                    400,
                    {"verified": False, "error": "No verification code requested for this email"},
                )
                return

            expected_code, expires_at = record
            if time.time() > expires_at:
                _PENDING_CODES.pop(email, None)
                self._send_json(
                    400,
                    {"verified": False, "error": "Verification code expired. Please request a new one."},
                )
                return

            if not secrets.compare_digest(entered, expected_code):
                self._send_json(
                    400,
                    {"verified": False, "error": "Invalid 6-digit verification code."},
                )
                return

            _PENDING_CODES.pop(email, None)
            self._send_json(200, {"verified": True})
            return

        self._send_json(404, {"error": "Not found"})


def main() -> None:
    _load_env_file()
    port = int(os.environ.get("PORT", "8000"))
    server = ThreadingHTTPServer(("0.0.0.0", port), VerificationHandler)
    print(f"PharmaFind Email Verification Server listening on http://0.0.0.0:{port}")
    server.serve_forever()


if __name__ == "__main__":
    main()
