"""texture import settings: ASTC for detail + mipmaps"""
import glob,os
for f in glob.glob('/home/user/viper_vr/tex/*.png'):
    if os.path.exists(f+'.import'): continue
    n=os.path.basename(f)[:-4];nr=n.endswith('_n');hq=nr or n[-2:]=='_h' or n[:2] in('O_','C_','R_','V_','Q1','Q2','Q3','Q4') or n=='Signs_c'
    open(f+'.import','w').write(f'''[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://tex/{n}.png"

[params]

compress/mode=2
compress/high_quality={"true" if hq else "false"}
compress/lossy_quality=0.7
compress/hdr_compression=1
compress/normal_map=2
compress/channel_pack=0
mipmaps/generate=true
mipmaps/limit=-1
roughness/mode=1
roughness/src_normal=""
process/fix_alpha_border={"false" if nr else "true"}
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=0
''')
