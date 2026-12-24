import os
from PIL import Image, ImageDraw

def create_pharmafind_icon(size):
    # Create high-res canvas (4x supersampling for ultra smooth antialiasing)
    scale = 4
    canvas_size = size * scale
    img = Image.new("RGBA", (canvas_size, canvas_size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    # 1. White rounded rectangle (Squircle) - Telegram style
    padding = int(canvas_size * 0.04)
    corner_radius = int(canvas_size * 0.22)
    box = [padding, padding, canvas_size - padding, canvas_size - padding]
    
    # Draw soft subtle shadow/border
    shadow_box = [padding - 2, padding - 2, canvas_size - padding + 2, canvas_size - padding + 2]
    draw.rounded_rectangle(shadow_box, radius=corner_radius + 2, fill=(0, 0, 0, 20))
    # Draw crisp white squircle
    draw.rounded_rectangle(box, radius=corner_radius, fill=(255, 255, 255, 255))

    # 2. Centered Circular Badge (Vibrant Teal/Emerald gradient simulation)
    circle_margin = int(canvas_size * 0.16)
    circle_box = [circle_margin, circle_margin, canvas_size - circle_margin, canvas_size - circle_margin]
    draw.ellipse(circle_box, fill=(15, 118, 110, 255)) # #0F766E

    # Inner subtle glow ring
    inner_margin = circle_margin + int(canvas_size * 0.015)
    draw.ellipse([inner_margin, inner_margin, canvas_size - inner_margin, canvas_size - inner_margin], 
                 outline=(20, 184, 166, 120), width=int(canvas_size * 0.01))

    # 3. Pharmacy Medical Cross & Pill Symbol (Crisp Pure White)
    cx, cy = canvas_size // 2, canvas_size // 2
    cross_w = int(canvas_size * 0.14)
    cross_len = int(canvas_size * 0.44)
    cr = int(cross_w * 0.35) # rounded caps

    # Vertical bar
    v_box = [cx - cross_w // 2, cy - cross_len // 2, cx + cross_w // 2, cy + cross_len // 2]
    draw.rounded_rectangle(v_box, radius=cr, fill=(255, 255, 255, 255))

    # Horizontal bar
    h_box = [cx - cross_len // 2, cy - cross_w // 2, cx + cross_len // 2, cy + cross_w // 2]
    draw.rounded_rectangle(h_box, radius=cr, fill=(255, 255, 255, 255))

    # Center heart/pill emblem cutout or locator dot
    center_r = int(cross_w * 0.32)
    draw.ellipse([cx - center_r, cy - center_r, cx + center_r, cy + center_r], fill=(15, 118, 110, 255))
    dot_r = int(center_r * 0.55)
    draw.ellipse([cx - dot_r, cy - dot_r, cx + dot_r, cy + dot_r], fill=(255, 255, 255, 255))

    # Downsample with high-quality Lanczos resampling
    img = img.resize((size, size), Image.Resampling.LANCZOS)
    return img

# Standard Android Mipmap Sizes
sizes = {
    "android/app/src/main/res/mipmap-mdpi/ic_launcher.png": 48,
    "android/app/src/main/res/mipmap-hdpi/ic_launcher.png": 72,
    "android/app/src/main/res/mipmap-xhdpi/ic_launcher.png": 96,
    "android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png": 144,
    "android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png": 192,
    "web/icons/Icon-192.png": 192,
    "web/icons/Icon-512.png": 512,
    "web/icons/Icon-maskable-192.png": 192,
    "web/icons/Icon-maskable-512.png": 512,
    "web/favicon.png": 64,
    "android/app/src/main/res/drawable-mdpi/splash_logo.png": 96,
    "android/app/src/main/res/drawable-hdpi/splash_logo.png": 144,
    "android/app/src/main/res/drawable-xhdpi/splash_logo.png": 192,
    "android/app/src/main/res/drawable-xxhdpi/splash_logo.png": 288,
    "android/app/src/main/res/drawable-xxxhdpi/splash_logo.png": 384,
}

for path, size in sizes.items():
    full_path = os.path.join(r"c:\Users\abel\.gemini\antigravity\scratch\pharmafind", path)
    os.makedirs(os.path.dirname(full_path), exist_ok=True)
    icon = create_pharmafind_icon(size)
    icon.save(full_path, "PNG")
    print(f"Generated {full_path} ({size}x{size})")

print("All icons successfully generated!")
