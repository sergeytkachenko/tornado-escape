import re
def T(s):
    out=[]
    for line in s.split("\n"):
        m=re.match(r'^( +)',line)
        if m:
            n=len(m.group(1)); line="\t"*(n//4)+" "*(n%4)+line[n:]
        out.append(line)
    return "\n".join(out)
class Doc:
    def __init__(self,path):
        self.path=path; self.s=open(path,encoding='utf-8').read()
    def rep(self,old,new,count=1):
        old=T(old); new=T(new)
        assert self.s.count(old)>=1, "NOT FOUND: "+old[:80]
        assert count!=1 or self.s.count(old)==1, "AMBIGUOUS(%d): %s"%(self.s.count(old),old[:80])
        self.s=self.s.replace(old,new)
    def between(self,start,end,new,keep_end=True):
        start=T(start); end=T(end)
        i=self.s.index(start); j=self.s.index(end,i+len(start))
        self.s=self.s[:i]+T(new)+self.s[j:]
    def save(self):
        open(self.path,'w',encoding='utf-8').write(self.s)
