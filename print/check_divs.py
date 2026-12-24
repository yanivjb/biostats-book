"""List ::: boxes that are opened but not closed (or closed twice) in each chapter."""
import re, sys
for f in sys.argv[1:]:
    stack, code, out = [], None, []
    for n, l in enumerate(open(f, encoding='utf-8'), 1):
        m = re.match(r'^\s*(`{3,}|~{3,})', l)
        if m:
            code = None if code else m.group(1)
            continue
        if code: continue
        if re.match(r'^\s{0,3}:::+\s*$', l):
            if stack: stack.pop()
            else: out.append(f'{f}:{n} closes a box that was never opened')
        elif re.match(r'^\s{0,3}:::+\s*\S', l): stack.append((n, l.strip()[:60]))
    out += [f'{f}:{n} never closed: {t}' for n, t in stack]
    print('\n'.join(out)) if out else None
