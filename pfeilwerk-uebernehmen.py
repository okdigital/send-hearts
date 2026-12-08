# Kopiert das aktuelle Pfeilwerk (../pfeilwerk/index.html) in die Sammlung und ergänzt Kopf, Heim-Link und Offline-Modus.
import pathlib, re
here = pathlib.Path(__file__).parent
src = (here.parent / "pfeilwerk" / "index.html").read_text(encoding="utf-8")
head = """<!doctype html>
<html lang="de">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<meta http-equiv="Content-Security-Policy" content="default-src 'self'; script-src 'self' 'unsafe-inline'; style-src 'self' 'unsafe-inline'; font-src 'self'; img-src 'self' data: blob:; media-src 'self' blob: mediastream:; connect-src 'self' https://*.supabase.co; worker-src 'self'; manifest-src 'self'; object-src 'none'; base-uri 'self'; form-action 'self'">
<meta name="referrer" content="no-referrer">
<link rel="manifest" href="../manifest.webmanifest">
<link rel="icon" href="../icon.svg" type="image/svg+xml">
<link rel="apple-touch-icon" href="../icon-192.png">
<meta name="apple-mobile-web-app-capable" content="yes">
<script src="../challenge-config.js"></script>
"""
home = '<a href="../index.html" class="hs-home" aria-label="Zur Spielesammlung" title="Zur Spielesammlung">⌂</a>'
style = '<style>.hs-home{display:inline-grid;place-items:center;width:34px;height:34px;margin-right:8px;border-radius:10px;border:1px solid currentColor;color:inherit;text-decoration:none;font-size:18px;vertical-align:middle;opacity:.7}</style>\n'
assert src.count("<h1>") == 1
# Schriften kommen aus ../fonts/ statt von Google (Datenschutz, offline).
src = src.replace('<link rel="preconnect" href="https://fonts.googleapis.com">\n', "")
src = re.sub(r'<link rel="stylesheet" href="https://fonts\.googleapis\.com/[^"]*">', '<link rel="stylesheet" href="../fonts/fonts.css">', src)
assert "fonts.googleapis" not in src
body = src.replace("<h1>", "<h1>" + home, 1)
i = body.find("<div class=\"app\">")
out = head + body[:i] + style + "</head>\n<body>\n" + body[i:] + """
<script src="../hs-update.js"></script>
</body>
</html>
"""
(here / "pfeilwerk" / "index.html").write_text(out, encoding="utf-8")
print("Pfeilwerk übernommen")
