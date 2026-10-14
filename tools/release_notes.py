"""Тексты выпуска из CHANGELOG.md.

    python tools/release_notes.py check  X.Y.Z    есть ли раздел «## X.Y.Z» с английской и русской частью
    python tools/release_notes.py github X.Y.Z    описание релиза на GitHub; SHA-256 архива — из окружения SHA256
    python tools/release_notes.py nexus  X.Y.Z    английские пункты простым текстом — список изменений на Nexus

Для X.Y.Z-rc1 и подобных берётся раздел X.Y.Z. Changelog страницы Nexus (BBCode) собирает
bbcode_changelog() — его вызывает tools/package.py.
"""
import os
import re
import sys
from pathlib import Path

CHANGELOG = Path(__file__).resolve().parent.parent / "CHANGELOG.md"
MOD = "auspex_vitals"


def sections() -> list[tuple[str, str, str]]:
    """(версия, английская часть, русская часть) по порядку файла — новые сверху."""
    text = re.sub(r"<!--.*?-->", "", CHANGELOG.read_text(encoding="utf-8"), flags=re.S)
    parts = re.split(r"^## +(\S+)[^\n]*\n", text, flags=re.M)
    result = []
    for version, body in zip(parts[1::2], parts[2::2]):
        halves = re.split(r"^---\s*$", body.strip(), maxsplit=1, flags=re.M)
        if len(halves) != 2 or not halves[0].strip() or not halves[1].strip():
            raise SystemExit(f"Раздел «## {version}»: нужны английская часть, строка «---» и русская часть")
        result.append((version, halves[0].strip(), halves[1].strip()))
    return result


def section(version: str) -> tuple[str, str]:
    base = version.split("-", 1)[0]
    for found, en, ru in sections():
        if found == base:
            return en, ru
    raise SystemExit(f"В CHANGELOG.md нет раздела «## {base}»")


def _items(text: str) -> list[str]:
    """Пункты «- …» без разметки Markdown."""
    items = []
    for line in text.splitlines():
        if line.startswith("- "):
            line = re.sub(r"\[([^\]]+)\]\([^)]+\)", r"\1", line[2:])
            items.append(line.replace("**", "").replace("`", "").strip())
    return items


def github(version: str) -> str:
    en, ru = section(version)
    sha = os.environ["SHA256"].upper()
    return "\n\n".join(
        [
            en,
            "---",
            ru,
            "---",
            "**Requirements / Требуется:** "
            "[Darktide Mod Loader](https://www.nexusmods.com/warhammer40kdarktide/mods/19), "
            "[Darktide Mod Framework](https://www.nexusmods.com/warhammer40kdarktide/mods/8).",
            "**Install:** extract the archive into `Warhammer 40,000 DARKTIDE\\mods` so that you get "
            "`mods\\auspex_vitals\\auspex_vitals.mod`; Vortex: Mod Manager Download on "
            "[Nexus Mods](https://www.nexusmods.com/warhammer40kdarktide/mods/1379). Settings are kept on update. / "
            "**Установка:** распакуйте архив в `Warhammer 40,000 DARKTIDE\\mods`, чтобы получилось "
            "`mods\\auspex_vitals\\auspex_vitals.mod`; через Vortex — Mod Manager Download на Nexus. "
            "Настройки при обновлении сохраняются.",
            f"SHA-256 `{MOD}-{version}.zip`: `{sha}`",
        ]
    ) + "\n"


def nexus(version: str) -> str:
    en, _ = section(version)
    items = _items(en)
    if not items:
        raise SystemExit(f"Раздел «## {version}»: в английской части нет пунктов «- …»")
    return "\n".join("- " + item for item in items) + "\n"


def bbcode_changelog() -> str:
    """Changelog для описания страницы Nexus: все версии, новые сверху, английские пункты."""
    blocks = []
    for version, en, _ in sections():
        items = "".join(f"[*]{item}\n" for item in _items(en))
        blocks.append(f"[b]{version}[/b]\n[list]\n{items}[/list]")
    return "\n".join(blocks)


def main() -> None:
    if len(sys.argv) != 3 or sys.argv[1] not in ("check", "github", "nexus"):
        raise SystemExit(__doc__)
    cmd, version = sys.argv[1], sys.argv[2]
    if cmd == "check":
        section(version)
        print(f"CHANGELOG.md: раздел {version.split('-', 1)[0]} на месте")
        return
    out = github(version) if cmd == "github" else nexus(version)
    sys.stdout.buffer.write(out.encode("utf-8"))


if __name__ == "__main__":
    main()
