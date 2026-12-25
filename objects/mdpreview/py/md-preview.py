#!/usr/bin/env python3
"""md-preview: render a markdown file like GitHub (real mermaid.js, auto-fit).

Generates a self-contained HTML (marked + mermaid inlined from
~/.local/share/md-preview) and prints the file:// URL.
"""
import json, os, sys, hashlib

LIB = os.path.expanduser("~/.local/share/md-preview")
OUT = os.path.expanduser("~/.cache/md-preview")
os.makedirs(OUT, exist_ok=True)

TEMPLATE = """<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8">
<title>__TITLE__</title>
<style>
  :root { color-scheme: light dark; }
  body { margin: 0; padding: 24px 40px; font-family: "Google Sans", "Segoe UI", system-ui, sans-serif;
         background: #ffffff; color: #24292f; }
  @media (prefers-color-scheme: dark) {
    body { background: #0d1117; color: #e6edf3; }
  }
  #content { max-width: 960px; margin: 0 auto; line-height: 1.6; }
  pre { background: rgba(127,127,127,.12); padding: 12px; border-radius: 6px; overflow: auto; }
  code { font-family: "JetBrainsMono Nerd Font", monospace; font-size: .9em; }
  .mermaid { display: flex; justify-content: center; margin: 16px 0; overflow: visible; }
  .mermaid svg { max-width: 100%; height: auto; }
  a { color: #58a6ff; }
  table { border-collapse: collapse; } td, th { border: 1px solid #8884; padding: 4px 10px; }
  blockquote { border-left: 3px solid #8886; margin-left: 0; padding-left: 16px; color: #888; }
</style>
</head>
<body>
<div id="content"></div>
<script>__MARKED__</script>
<script>__MERMAID__</script>
<script>
const MD = __MD__;
const dark = matchMedia('(prefers-color-scheme: dark)').matches;
mermaid.initialize({ startOnLoad: false, securityLevel: 'loose',
  theme: dark ? 'dark' : 'default',
  fontFamily: dark ? '"Google Sans", sans-serif' : '"Google Sans", sans-serif',
  flowchart: { htmlLabels: true } });
document.getElementById('content').innerHTML = marked.parse(MD);
document.querySelectorAll('pre > code.language-mermaid').forEach(el => {
  const div = document.createElement('div');
  div.className = 'mermaid';
  div.textContent = el.textContent;
  el.parentElement.replaceWith(div);
});
mermaid.run({ querySelector: '.mermaid' }).catch(e => console.error(e));
</script>
</body>
</html>
"""

def main():
    path = os.path.abspath(sys.argv[1])
    md = open(path, encoding='utf-8').read()
    marked = open(os.path.join(LIB, 'marked.min.js'), encoding='utf-8').read()
    mermaid = open(os.path.join(LIB, 'mermaid.min.js'), encoding='utf-8').read()
    html = (TEMPLATE
            .replace('__TITLE__', os.path.basename(path))
            .replace('__MARKED__', marked)
            .replace('__MERMAID__', mermaid)
            .replace('__MD__', json.dumps(md)))
    name = hashlib.md5(path.encode()).hexdigest()[:10] + '-' + os.path.basename(path) + '.html'
    out = os.path.join(OUT, name)
    with open(out, 'w', encoding='utf-8') as f:
        f.write(html)
    print('file://' + out)

if __name__ == '__main__':
    main()
