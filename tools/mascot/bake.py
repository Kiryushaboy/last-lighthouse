import importlib.util,sys
spec=importlib.util.spec_from_file_location('g','gen.py')
src=open(__import__('os').path.join(__import__('os').path.dirname(__file__),'gen.py')).read().split("V=[('А'")[0]
exec(src)
defs=open(__import__('os').path.join(__import__('os').path.dirname(__file__),'index.html')).read().split('<defs>')[1].split('</defs>')[0]
def page(vb,w,h,body):
    return f'<!DOCTYPE html><html><body style="margin:0;background:transparent"><svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="{vb}"><defs>{defs}</defs>{body}</svg></body></html>'
# portrait without ground shadow
fr=A_front().split('/>',1)[1]
open('face.html','w').write(page('-150 -168 300 290',300,290,fr))
tp=A_top()
open('top.html','w').write(page('-74 -74 148 148',192,192,tp))
