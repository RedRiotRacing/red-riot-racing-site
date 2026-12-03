from pathlib import Path
from PIL import Image
import re, shutil, zipfile
root=Path('/mnt/data/rr_v624_build'); site=root/'red-riot-racing'; assets=site/'assets'
original=Image.open('/mnt/data/a_transparent_background_logo_image_a_clean_vecto.png').convert('RGBA')
bbox=original.getchannel('A').getbbox()
logo=original.crop(bbox)
logo.save(assets/'mcpherson-college-full-transparent.png', optimize=True)
js=assets/'app.js'; code=js.read_text()
old='<img class="rr-v64-college-mark" src="/assets/mcpherson-college-official-m.svg" alt="McPherson College" width="40" height="40">'
new='<img class="rr-v64-college-mark rr-v624-college-lockup" src="/assets/mcpherson-college-full-transparent.png" alt="McPherson College" width="2069" height="655">'
assert code.count(old)==1, code.count(old)
js.write_text(code.replace(old,new))
css=assets/'editorial.css'
css.write_text(css.read_text()+'''\n/* V6.24: use approved transparent full McPherson College logo in homepage kicker. */\n.rr-v64-college-mark.rr-v624-college-lockup {width:clamp(148px,17vw,230px);height:auto;aspect-ratio:2069/655;object-fit:contain;flex:none;}\n@media(max-width:560px){.rr-v64-college-mark.rr-v624-college-lockup{width:clamp(130px,38vw,178px)}}\n''')
for p in site.glob('*.html'):
    s=p.read_text().replace('?v=6.23','?v=6.24')
    p.write_text(s)
installer=root/'INSTALL-V5-PREVIEW.command'
s=installer.read_text().replace('Pre-V623','Pre-V624').replace('V6.23 preview installed','V6.24 preview installed')
installer.write_text(s)
installer.chmod(0o755)
readme=root/'CMS-EXPANSION-README.md'
readme.write_text('''# Red Riot Racing V6.24 — College Logo Update\n\n- Replaced only the isolated M in the **home-page hero kicker** with the approved full McPherson College transparent PNG lockup.\n- The white letter M and red square are preserved in the artwork; the outside background is transparent.\n- Other college logos on the About, Sponsors and footer sections remain unchanged.\n- All page layouts, text, CMS data and existing dark gray backgrounds are unchanged.\n- Updated HTML asset versions to 6.24 to help browsers retrieve the new layout and graphic.\n- Run `INSTALL-V5-PREVIEW.command` from the extracted package on the `redesign-preview` Git branch. The installer backs up and preserves existing CMS JSON and media.\n''')
history=root/'VERSION-HISTORY-CONSOLIDATED.txt'
with history.open('a') as h:
    h.write('\n\nV6.24 — Replaced home-page isolated M mark with user-approved transparent full McPherson College logo, white M preserved in red square. Other pages unchanged.\n')
# Do not package script or other temporary files
out=Path('/mnt/data/Red-Riot-Racing-V6.24-COMPLETE-SAFE-SWAP.zip')
with zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED,compresslevel=6) as z:
    for p in root.rglob('*'):
        if p.is_file() and p.name!='make_v624.py':
            z.write(p,p.relative_to(root))
print('output:',out,out.stat().st_size,'logo:',logo.size)
