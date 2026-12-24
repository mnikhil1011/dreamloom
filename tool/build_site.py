#!/usr/bin/env python3
"""Builds docs/privacy.html, support.html and delete.html from store/*.md (GitHub
Pages site).

Usage: python3 tool/build_site.py [contact-email]
The contact email replaces CONTACT_EMAIL; without it the placeholder stays.
"""
import html
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def inline(text):
    text = html.escape(text, quote=False)
    text = re.sub(r'\[([^\]]+)\]\((https?://[^)]+)\)', r'<a href="\2">\1</a>', text)
    text = re.sub(r'\*\*([^*]+)\*\*', r'<strong>\1</strong>', text)
    text = re.sub(r'(?<![\w*])_([^_]+)_(?!\w)', r'<em>\1</em>', text)
    return text


def markdown(md):
    out, para, items = [], [], []

    def flush():
        if para:
            out.append('<p>' + inline(' '.join(para)) + '</p>')
            para.clear()
        if items:
            out.append('<ul>' + ''.join(f'<li>{inline(i)}</li>' for i in items) + '</ul>')
            items.clear()

    for line in md.splitlines():
        if not line.strip():
            flush()
        elif line.startswith('#'):
            flush()
            level = len(line) - len(line.lstrip('#'))
            out.append(f'<h{level}>{inline(line[level:].strip())}</h{level}>')
        elif line.startswith('- '):
            if para:
                flush()
            items.append(line[2:])
        else:
            para.append(line.strip())
    flush()
    return '\n'.join(out)


PAGE = '''<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{title}</title>
<link rel="stylesheet" href="style.css">
</head>
<body>
<main>
{body}
<p class="back"><a href="index.html">Dreamloom home</a></p>
</main>
</body>
</html>
'''


PAGES = [
    ('privacy', 'Dreamloom privacy policy'),
    ('support', 'Dreamloom help and feedback'),
    ('delete', 'Delete your Dreamloom account'),
]


def main():
    email = sys.argv[1] if len(sys.argv) > 1 else None
    for name, title in PAGES:
        with open(os.path.join(ROOT, 'store', f'{name}.md'), encoding='utf-8') as f:
            body = markdown(f.read())
        if email:
            body = body.replace('CONTACT_EMAIL', f'<a href="mailto:{html.escape(email)}">{html.escape(email)}</a>')
        with open(os.path.join(ROOT, 'docs', f'{name}.html'), 'w', encoding='utf-8') as f:
            f.write(PAGE.format(title=title, body=body))
        print(f'wrote docs/{name}.html')


if __name__ == '__main__':
    main()
