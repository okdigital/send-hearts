# Kopiert das aktuelle Pfeilwerk (../pfeilwerk/index.html) in die Sammlung und ergänzt Kopf, Heim-Link und Offline-Modus.
import pathlib
here = pathlib.Path(__file__).parent
src = (here.parent / "pfeilwerk" / "index.html").read_text(encoding="utf-8")
head = """<!doctype html>
<html lang="de">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<link rel="manifest" href="../manifest.webmanifest">
<link rel="icon" href="../icon.svg" type="image/svg+xml">
<link rel="apple-touch-icon" href="../icon-192.png">
<meta name="apple-mobile-web-app-capable" content="yes">
"""
home = '<a href="../index.html" class="hs-home" aria-label="Zur Spielesammlung" title="Zur Spielesammlung">⌂</a>'
style = '<style>.hs-home{display:inline-grid;place-items:center;width:34px;height:34px;margin-right:8px;border-radius:10px;border:1px solid currentColor;color:inherit;text-decoration:none;font-size:18px;vertical-align:middle;opacity:.7}</style>\n'
assert src.count("<h1>") == 1
body = src.replace("<h1>", "<h1>" + home, 1)
i = body.find("<div class=\"app\">")
out = head + body[:i] + style + "</head>\n<body>\n" + body[i:] + """
<script>if ("serviceWorker" in navigator && location.protocol === "https:") { try { navigator.serviceWorker.register("../sw.js", { scope: "../" }).catch(() => {}); } catch (e) {} }</script>
</body>
</html>
"""
(here / "pfeilwerk" / "index.html").write_text(out, encoding="utf-8")
print("Pfeilwerk übernommen")
