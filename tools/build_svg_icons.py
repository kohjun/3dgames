#!/usr/bin/env python3
"""Generate crisp PEAK / BOMBANANA-inspired chunky-ink SVG icons into assets/icons/."""
from pathlib import Path
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parent.parent
ICONS_DIR = ROOT / "assets" / "icons"
INK = "#2A211B"

SVG_HEADER = (
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="64" height="64">\n'
)
SVG_FOOTER = "\n</svg>\n"


def wrap(body: str) -> str:
    return SVG_HEADER + body.strip() + SVG_FOOTER


ICONS: dict[str, str] = {
    # --- Roles ---
    "role_head": wrap(f"""
  <circle cx="32" cy="36" r="22" fill="#FFF4D6" stroke="{INK}" stroke-width="3.5"/>
  <ellipse cx="32" cy="40" rx="15" ry="13" fill="#63D471" stroke="{INK}" stroke-width="3.2"/>
  <ellipse cx="26" cy="38" rx="3.2" ry="4.2" fill="{INK}"/>
  <ellipse cx="38" cy="38" rx="3.2" ry="4.2" fill="{INK}"/>
  <circle cx="25" cy="36.6" r="1.2" fill="#FFFFFF"/>
  <circle cx="37" cy="36.6" r="1.2" fill="#FFFFFF"/>
  <path d="M18 46 Q25 41 32 45 Q39 41 46 46 Q41 51 32 48 Q23 51 18 46 Z" fill="#4A3222" stroke="{INK}" stroke-width="2.4" stroke-linejoin="round"/>
  <path d="M12 27 L52 27 L49 31 L15 31 Z" fill="#3B485C" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>
  <path d="M19 27 L23 13 L41 13 L45 27 Z" fill="#4B5B73" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>
  <rect x="20.5" y="22.5" width="23" height="4.5" fill="#F4A62A" stroke="{INK}" stroke-width="2"/>
"""),
    "role_torso": wrap(f"""
  <rect x="14" y="10" width="36" height="44" rx="10" fill="#E3B978" stroke="{INK}" stroke-width="3.5"/>
  <path d="M22 10 L32 24 L42 10" fill="#C49453" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>
  <line x1="32" y1="24" x2="32" y2="54" stroke="{INK}" stroke-width="3"/>
  <circle cx="26" cy="31" r="2.8" fill="#4A3222"/>
  <circle cx="26" cy="42" r="2.8" fill="#4A3222"/>
  <circle cx="11" cy="35" r="7.5" fill="#63D471" stroke="{INK}" stroke-width="3"/>
  <circle cx="53" cy="35" r="7.5" fill="#63D471" stroke="{INK}" stroke-width="3"/>
  <circle cx="7" cy="29" r="3" fill="#8BF08E" stroke="{INK}" stroke-width="2.2"/>
  <circle cx="57" cy="29" r="3" fill="#8BF08E" stroke="{INK}" stroke-width="2.2"/>
"""),
    "role_legs": wrap(f"""
  <ellipse cx="32" cy="51" rx="25" ry="8" fill="none" stroke="#36C5F0" stroke-width="3.2"/>
  <ellipse cx="32" cy="51" rx="16" ry="4.5" fill="none" stroke="#9B72FF" stroke-width="2.6"/>
  <path d="M14 10 L50 10 L54 34 L10 34 Z" fill="#D5A664" stroke="{INK}" stroke-width="3.4" stroke-linejoin="round"/>
  <rect x="17" y="34" width="11" height="14" rx="4" fill="#63D471" stroke="{INK}" stroke-width="3"/>
  <rect x="36" y="34" width="11" height="14" rx="4" fill="#63D471" stroke="{INK}" stroke-width="3"/>
  <ellipse cx="21" cy="49" rx="8" ry="4.5" fill="#49B85B" stroke="{INK}" stroke-width="2.8"/>
  <ellipse cx="43" cy="49" rx="8" ry="4.5" fill="#49B85B" stroke="{INK}" stroke-width="2.8"/>
"""),
    # --- Overlord & Mission Flow ---
    "crown_overlord": wrap(f"""
  <path d="M10 46 L14 20 L25 32 L32 14 L39 32 L50 20 L54 46 Z" fill="#FFC83D" stroke="{INK}" stroke-width="3.6" stroke-linejoin="round"/>
  <rect x="10" y="44" width="44" height="9" rx="4" fill="#E69B1E" stroke="{INK}" stroke-width="3.4"/>
  <polygon points="32,26 37,34 32,41 27,34" fill="#8F4BFF" stroke="{INK}" stroke-width="2.4" stroke-linejoin="round"/>
  <circle cx="14" cy="18" r="4" fill="#FF5A5F" stroke="{INK}" stroke-width="2.5"/>
  <circle cx="32" cy="12" r="4.5" fill="#38D39F" stroke="{INK}" stroke-width="2.5"/>
  <circle cx="50" cy="18" r="4" fill="#FF5A5F" stroke="{INK}" stroke-width="2.5"/>
"""),
    "mission_item": wrap(f"""
  <rect x="12" y="18" width="40" height="36" rx="7" fill="#FFCE54" stroke="{INK}" stroke-width="3.5"/>
  <rect x="10" y="14" width="44" height="11" rx="4" fill="#FF8C42" stroke="{INK}" stroke-width="3.5"/>
  <rect x="28" y="14" width="8" height="40" fill="#E84A5F" stroke="{INK}" stroke-width="2.8"/>
  <circle cx="26" cy="11" r="5" fill="#E84A5F" stroke="{INK}" stroke-width="2.8"/>
  <circle cx="38" cy="11" r="5" fill="#E84A5F" stroke="{INK}" stroke-width="2.8"/>
"""),
    "mission_checkout": wrap(f"""
  <rect x="10" y="28" width="44" height="24" rx="6" fill="#4CC3A1" stroke="{INK}" stroke-width="3.5"/>
  <rect x="16" y="14" width="32" height="16" rx="4" fill="#FAF3E0" stroke="{INK}" stroke-width="3.2"/>
  <rect x="21" y="18" width="22" height="8" rx="2" fill="#35E0A1" stroke="{INK}" stroke-width="2.2"/>
  <rect x="16" y="36" width="32" height="9" rx="3" fill="#2A4D45" stroke="{INK}" stroke-width="2.4"/>
  <circle cx="43" cy="40.5" r="2.2" fill="#FFD166"/>
"""),
    "mission_exit": wrap(f"""
  <rect x="10" y="10" width="44" height="44" rx="8" fill="#2DC68D" stroke="{INK}" stroke-width="3.6"/>
  <rect x="16" y="16" width="14" height="32" rx="3" fill="#B8F3DD" stroke="{INK}" stroke-width="2.8"/>
  <rect x="34" y="16" width="14" height="32" rx="3" fill="#B8F3DD" stroke="{INK}" stroke-width="2.8"/>
  <path d="M24 32 L40 32 M34 25 L41 32 L34 39" fill="none" stroke="{INK}" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/>
"""),
    "check_done": wrap(f"""
  <circle cx="32" cy="32" r="24" fill="#2DC68D" stroke="{INK}" stroke-width="3.8"/>
  <path d="M20 33 L29 42 L45 23" fill="none" stroke="#FFFDF5" stroke-width="6.5" stroke-linecap="round" stroke-linejoin="round"/>
"""),
    "check_todo": wrap(f"""
  <rect x="11" y="11" width="42" height="42" rx="10" fill="#FFF8E8" stroke="{INK}" stroke-width="3.8"/>
  <rect x="19" y="19" width="26" height="26" rx="5" fill="#EFE4C8"/>
"""),
    "alert_eye": wrap(f"""
  <path d="M6 32 Q32 10 58 32 Q32 54 6 32 Z" fill="#FFFDF5" stroke="{INK}" stroke-width="3.8" stroke-linejoin="round"/>
  <circle cx="32" cy="32" r="12" fill="#F25F4C" stroke="{INK}" stroke-width="3.2"/>
  <circle cx="32" cy="32" r="5.5" fill="{INK}"/>
  <circle cx="28" cy="28" r="2.5" fill="#FFFFFF"/>
"""),
    # --- HEAD Facial Expression Fixes ---
    "face_mustache": wrap(f"""
  <circle cx="32" cy="32" r="26" fill="#FFF3D6" stroke="{INK}" stroke-width="3.4"/>
  <path d="M10 37 C14 25 25 23 32 30 C39 23 50 25 54 37 C46 43 38 41 32 36 C26 41 18 43 10 37 Z" fill="#4B3121" stroke="{INK}" stroke-width="3.2" stroke-linejoin="round"/>
"""),
    "face_eyes": wrap(f"""
  <circle cx="32" cy="32" r="26" fill="#DDF8C8" stroke="{INK}" stroke-width="3.4"/>
  <circle cx="22" cy="31" r="10.5" fill="#FFFFFF" stroke="{INK}" stroke-width="3.2"/>
  <circle cx="42" cy="31" r="10.5" fill="#FFFFFF" stroke="{INK}" stroke-width="3.2"/>
  <circle cx="20" cy="29" r="4.2" fill="{INK}"/>
  <circle cx="44" cy="33" r="4.2" fill="{INK}"/>
  <circle cx="18.5" cy="27.5" r="1.5" fill="#FFFFFF"/>
  <circle cx="42.5" cy="31.5" r="1.5" fill="#FFFFFF"/>
"""),
    "face_mouth": wrap(f"""
  <circle cx="32" cy="32" r="26" fill="#DDF8C8" stroke="{INK}" stroke-width="3.4"/>
  <path d="M14 27 Q32 50 50 27 Q32 35 14 27 Z" fill="#E84A5F" stroke="{INK}" stroke-width="3.2" stroke-linejoin="round"/>
  <polygon points="22,31 27,31 24.5,38" fill="#FFFFFF" stroke="{INK}" stroke-width="2"/>
  <polygon points="37,31 42,31 39.5,38" fill="#FFFFFF" stroke="{INK}" stroke-width="2"/>
"""),
    "face_ok": wrap(f"""
  <circle cx="32" cy="32" r="25" fill="#FFE0B5" stroke="{INK}" stroke-width="3.5"/>
  <circle cx="23" cy="27" r="3.2" fill="{INK}"/>
  <circle cx="41" cy="27" r="3.2" fill="{INK}"/>
  <path d="M22 39 Q32 47 42 39" fill="none" stroke="{INK}" stroke-width="3.6" stroke-linecap="round"/>
"""),
    # --- HEAD Appearance Clues ---
    "shape_carton": wrap(f"""
  <polygon points="18,22 32,9 46,22" fill="#8CD4FF" stroke="{INK}" stroke-width="3.4" stroke-linejoin="round"/>
  <rect x="18" y="22" width="28" height="33" rx="3" fill="#FFFDF6" stroke="{INK}" stroke-width="3.4"/>
  <rect x="23" y="30" width="18" height="14" rx="3" fill="#4BA3F5" stroke="{INK}" stroke-width="2.4"/>
"""),
    "shape_flatbox": wrap(f"""
  <polygon points="8,30 32,16 56,30 32,44" fill="#FFD166" stroke="{INK}" stroke-width="3.4" stroke-linejoin="round"/>
  <polygon points="8,30 32,44 32,53 8,39" fill="#F09D38" stroke="{INK}" stroke-width="3.4" stroke-linejoin="round"/>
  <polygon points="56,30 32,44 32,53 56,39" fill="#D97A28" stroke="{INK}" stroke-width="3.4" stroke-linejoin="round"/>
"""),
    "shape_can": wrap(f"""
  <rect x="18" y="14" width="28" height="37" rx="6" fill="#49D49D" stroke="{INK}" stroke-width="3.4"/>
  <ellipse cx="32" cy="14" rx="14" ry="5" fill="#DCE6EC" stroke="{INK}" stroke-width="3.2"/>
  <ellipse cx="32" cy="51" rx="14" ry="5" fill="#32AE7E" stroke="{INK}" stroke-width="3.2"/>
  <polygon points="34,22 25,34 32,34 29,44 39,31 32,31" fill="#FFE45E" stroke="{INK}" stroke-width="2" stroke-linejoin="round"/>
"""),
    "size_large": wrap(f"""
  <rect x="10" y="10" width="44" height="44" rx="8" fill="#FFD166" stroke="{INK}" stroke-width="3.8"/>
  <path d="M18 26 L18 18 L26 18 M46 38 L46 46 L38 46" fill="none" stroke="{INK}" stroke-width="3.6" stroke-linecap="round" stroke-linejoin="round"/>
  <line x1="19" y1="19" x2="45" y2="45" stroke="{INK}" stroke-width="3.4" stroke-linecap="round"/>
"""),
    "size_medium": wrap(f"""
  <rect x="16" y="16" width="32" height="32" rx="7" fill="#70D6FF" stroke="{INK}" stroke-width="3.8"/>
  <circle cx="32" cy="32" r="5" fill="#FFFDF5" stroke="{INK}" stroke-width="2.6"/>
"""),
    "size_small": wrap(f"""
  <rect x="22" y="22" width="20" height="20" rx="5" fill="#A0E8AF" stroke="{INK}" stroke-width="3.6"/>
  <path d="M10 10 L18 18 M54 10 L46 18 M10 54 L18 46 M54 54 L46 46" stroke="{INK}" stroke-width="3.2" stroke-linecap="round"/>
"""),
    "color_badge": wrap(f"""
  <path d="M32 8 C32 8 52 28 52 41 C52 52 43 58 32 58 C21 58 12 52 12 41 C12 28 32 8 32 8 Z" fill="#FFFFFF" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
  <path d="M22 39 C22 33 26 27 29 23" fill="none" stroke="#E5E5E5" stroke-width="3.5" stroke-linecap="round"/>
"""),
    # --- TORSO Tactile Clues & Hands ---
    "feel_cold": wrap(f"""
  <circle cx="32" cy="32" r="25" fill="#D8F3FF" stroke="{INK}" stroke-width="3.2"/>
  <line x1="32" y1="11" x2="32" y2="53" stroke="#1E88E5" stroke-width="4.4" stroke-linecap="round"/>
  <line x1="14" y1="21.5" x2="50" y2="42.5" stroke="#1E88E5" stroke-width="4.4" stroke-linecap="round"/>
  <line x1="50" y1="21.5" x2="14" y2="42.5" stroke="#1E88E5" stroke-width="4.4" stroke-linecap="round"/>
  <circle cx="32" cy="32" r="5.5" fill="#FFFDF5" stroke="{INK}" stroke-width="2.6"/>
"""),
    "feel_warm": wrap(f"""
  <circle cx="32" cy="32" r="25" fill="#FFE6D4" stroke="{INK}" stroke-width="3.2"/>
  <path d="M21 48 C16 39 26 34 21 24 C19 20 22 15 22 15" fill="none" stroke="#EE5236" stroke-width="4.5" stroke-linecap="round"/>
  <path d="M32 48 C27 39 37 34 32 24 C30 20 33 15 33 15" fill="none" stroke="#FF8C2E" stroke-width="4.5" stroke-linecap="round"/>
  <path d="M43 48 C38 39 48 34 43 24 C41 20 44 15 44 15" fill="none" stroke="#EE5236" stroke-width="4.5" stroke-linecap="round"/>
"""),
    "feel_stiff": wrap(f"""
  <polygon points="32,8 55,21 55,43 32,56 9,43 9,21" fill="#F4B860" stroke="{INK}" stroke-width="3.6" stroke-linejoin="round"/>
  <polyline points="9,21 32,33 55,21" fill="none" stroke="{INK}" stroke-width="3.2" stroke-linejoin="round"/>
  <line x1="32" y1="33" x2="32" y2="56" stroke="{INK}" stroke-width="3.2"/>
"""),
    "feel_smooth": wrap(f"""
  <circle cx="32" cy="32" r="23" fill="#6EE7C8" stroke="{INK}" stroke-width="3.6"/>
  <path d="M18 28 C19 20 26 16 33 16" fill="none" stroke="#FFFFFF" stroke-width="5" stroke-linecap="round"/>
  <circle cx="40" cy="19" r="2.6" fill="#FFFFFF"/>
"""),
    "feel_heavy": wrap(f"""
  <path d="M23 22 C23 13 41 13 41 22" fill="none" stroke="{INK}" stroke-width="5" stroke-linecap="round"/>
  <path d="M14 23 L50 23 L55 53 L9 53 Z" fill="#5A6978" stroke="{INK}" stroke-width="3.6" stroke-linejoin="round"/>
  <line x1="22" y1="38" x2="42" y2="38" stroke="#FFD166" stroke-width="4" stroke-linecap="round"/>
"""),
    "feel_light": wrap(f"""
  <path d="M14 52 C18 26 34 12 52 10 C49 28 38 42 18 46 Z" fill="#FFF4C2" stroke="{INK}" stroke-width="3.4" stroke-linejoin="round"/>
  <path d="M12 54 L46 16" stroke="{INK}" stroke-width="3" stroke-linecap="round"/>
"""),
    "hand_grab": wrap(f"""
  <rect x="20" y="30" width="24" height="22" rx="9" fill="#63D471" stroke="{INK}" stroke-width="3.4"/>
  <rect x="16" y="14" width="8" height="22" rx="4" fill="#63D471" stroke="{INK}" stroke-width="3"/>
  <rect x="28" y="10" width="8" height="24" rx="4" fill="#63D471" stroke="{INK}" stroke-width="3"/>
  <rect x="40" y="15" width="8" height="21" rx="4" fill="#63D471" stroke="{INK}" stroke-width="3"/>
  <circle cx="20" cy="15" r="3" fill="#B5FFA8"/>
  <circle cx="32" cy="11" r="3" fill="#B5FFA8"/>
  <circle cx="44" cy="16" r="3" fill="#B5FFA8"/>
"""),
    # --- LEGS Height & Floor Vibration Sonar ---
    "height_high": wrap(f"""
  <rect x="10" y="10" width="44" height="10" rx="4" fill="#5CC8FF" stroke="{INK}" stroke-width="3.2"/>
  <path d="M32 54 L32 25 M20 36 L32 24 L44 36" fill="none" stroke="{INK}" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>
"""),
    "height_mid": wrap(f"""
  <rect x="10" y="27" width="44" height="10" rx="4" fill="#FFC857" stroke="{INK}" stroke-width="3.2"/>
  <circle cx="32" cy="32" r="7" fill="#FFFDF5" stroke="{INK}" stroke-width="3.2"/>
"""),
    "height_low": wrap(f"""
  <rect x="10" y="44" width="44" height="10" rx="4" fill="#B185FF" stroke="{INK}" stroke-width="3.2"/>
  <path d="M32 10 L32 39 M20 28 L32 40 L44 28" fill="none" stroke="{INK}" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>
"""),
    "sonar_wave": wrap(f"""
  <circle cx="32" cy="32" r="24" fill="none" stroke="#36C5F0" stroke-width="3.6"/>
  <circle cx="32" cy="32" r="15" fill="none" stroke="#9B72FF" stroke-width="3.6"/>
  <circle cx="32" cy="32" r="6.5" fill="#FFCE54" stroke="{INK}" stroke-width="3"/>
"""),
    "sense_blind": wrap(f"""
  <rect x="8" y="21" width="48" height="22" rx="11" fill="#322924" stroke="{INK}" stroke-width="3.4"/>
  <path d="M18 32 Q24 27 30 32" fill="none" stroke="#FFE4A3" stroke-width="3.2" stroke-linecap="round"/>
  <path d="M34 32 Q40 27 46 32" fill="none" stroke="#FFE4A3" stroke-width="3.2" stroke-linecap="round"/>
"""),
    "audio_speaker": wrap(f"""
  <polygon points="12,24 24,24 36,14 36,50 24,40 12,40" fill="#FFD166" stroke="{INK}" stroke-width="3.4" stroke-linejoin="round"/>
  <path d="M43 23 C48 28 48 36 43 41" fill="none" stroke="#2DC68D" stroke-width="4" stroke-linecap="round"/>
  <path d="M49 17 C57 25 57 39 49 47" fill="none" stroke="#36C5F0" stroke-width="4" stroke-linecap="round"/>
"""),
}


def main() -> None:
    ICONS_DIR.mkdir(parents=True, exist_ok=True)
    for name, svg in ICONS.items():
        ET.fromstring(svg)  # strict XML check
        out = ICONS_DIR / f"{name}.svg"
        out.write_text(svg, encoding="utf-8")
    print(f"Generated and XML-validated {len(ICONS)} SVG icons in {ICONS_DIR}")


if __name__ == "__main__":
    main()
