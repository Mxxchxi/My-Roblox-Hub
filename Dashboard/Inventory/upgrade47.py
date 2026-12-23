"""Keep V46 diagnostics and existing trade safeguards enabled for APL 7.9.74."""
import sys
from pathlib import Path
p=Path(sys.argv[1])
s=p.read_text()
assert '7.9.73 · V46' in s and "'7.9.73'].includes" in s
s=s.replace("'7.9.73'].includes","'7.9.73','7.9.74'].includes")
s=s.replace('7.9.73 · V46','7.9.74 · V47').replace(r'content=\"7.9.73\"',r'content=\"7.9.74\"')
p.write_text(s)
