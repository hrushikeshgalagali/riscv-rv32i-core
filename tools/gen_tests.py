"""Generate independent RV32I signature tests; standard library only."""
from pathlib import Path
import random

MASK=0xffffffff
OUT=Path("build")
OUT.mkdir(exist_ok=True)
def u32(x): return x&MASK
def s32(x): return x if x<0x80000000 else x-0x100000000
def i(op,rd,f3,rs,imm): return ((imm&4095)<<20)|(rs<<15)|(f3<<12)|(rd<<7)|op
def r(rd,f3,rs1,rs2,f7=0):return (f7<<25)|(rs2<<20)|(rs1<<15)|(f3<<12)|(rd<<7)|0x33
def s(f3,rs1,rs2,imm):return (((imm>>5)&127)<<25)|(rs2<<20)|(rs1<<15)|(f3<<12)|((imm&31)<<7)|0x23
def b(f3,rs1,rs2,off):return (((off>>12)&1)<<31)|(((off>>5)&63)<<25)|(rs2<<20)|(rs1<<15)|(f3<<12)|(((off>>1)&15)<<8)|(((off>>11)&1)<<7)|0x63
def j(rd,off):return (((off>>20)&1)<<31)|(((off>>1)&1023)<<21)|(((off>>11)&1)<<20)|(((off>>12)&255)<<12)|(rd<<7)|0x6f
def u(op,rd,imm):return (imm&0xfffff000)|(rd<<7)|op
def dump(path,values):path.write_text("".join(f"{u32(x):08x}\n" for x in values))
class Program:
    def __init__(self):
        self.code=[]; self.sig=[]
    @property
    def pc(self):return 4*len(self.code)
    def emit(self,inst):self.code.append(inst)
    def li(self,rd,val):
        low=(val&0xfff)
        if low>=0x800:low-=0x1000
        self.emit(u(0x37,rd,val-low));self.emit(i(0x13,rd,0,rd,low))
    def check(self,reg,val):
        self.emit(s(2,31,reg,0));self.sig.append(u32(val))
    def output(self,name,cause):
        dump(OUT/(name+".hex"),self.code)
        dump(OUT/(name+".sig"),self.sig)
        return name,len(self.sig),cause,len(self.code)

def main(seed=2026):
    p=Program();p.li(31,0x100);p.li(1,0x80000003);p.li(2,7)
    p.emit(i(0x13,0,0,0,99));p.check(0,0)
    ops=[(0,0,lambda a,b:a+b),(0,32,lambda a,b:a-b),(1,0,lambda a,b:a<<(b&31)),
         (2,0,lambda a,b:int(s32(a)<s32(b))),(3,0,lambda a,b:int(a<b)),(4,0,lambda a,b:a^b),
         (5,0,lambda a,b:a>>(b&31)),(5,32,lambda a,b:s32(a)>>(b&31)),(6,0,lambda a,b:a|b),(7,0,lambda a,b:a&b)]
    for f3,f7,ref in ops:
        p.emit(r(3,f3,1,2,f7));p.check(3,ref(0x80000003,7))
    imm= -13; a=0x80000003
    for f3,ref in [(0,a+imm),(2,int(s32(a)<imm)),(3,int(a<u32(imm))),(4,a^u32(imm)),(6,a|u32(imm)),(7,a&u32(imm))]:
        p.emit(i(0x13,3,f3,1,imm));p.check(3,ref)
    for f3,enc,ref in [(1,5,a<<5),(5,5,a>>5),(5,0x405,s32(a)>>5)]:
        p.emit(i(0x13,3,f3,1,enc));p.check(3,ref)
    p.li(4,0x80ff7f01);p.emit(s(2,0,4,0x20))
    for f3,offset,expected in [(0,0x20,1),(0,0x22,-1),(4,0x23,128),(1,0x22,-32513),(5,0x22,0x80ff),(2,0x20,0x80ff7f01)]:
        p.emit(i(0x03,3,f3,0,offset));p.check(3,expected)
    p.li(4,0x12345678);p.emit(s(0,0,4,0x21));p.emit(s(1,0,4,0x22))
    p.emit(i(0x03,3,2,0,0x20));p.check(3,0x56787801)
    # Every branch direction and type. Wrong path writes 99 instead of 1.
    p.li(1,-1);p.li(2,1)
    for f3,taken in [(0,False),(1,True),(4,True),(5,False),(6,False),(7,True)]:
        p.emit(i(0x13,3,0,0,1))
        p.emit(b(f3,1,2,8));p.emit(i(0x13,3,0,0,99));p.check(3,1 if taken else 99)
    for f3,taken in [(0,True),(1,False),(4,False),(5,True),(6,True),(7,False)]:
        p.emit(i(0x13,3,0,0,1))
        p.emit(b(f3,2,1 if f3 not in (0,1) else 2,8));p.emit(i(0x13,3,0,0,99));p.check(3,1 if taken else 99)
    pc=p.pc;p.emit(u(0x17,3,0x12345000));p.check(3,pc+0x12345000)
    pc=p.pc;p.emit(j(3,8));p.emit(i(0x13,3,0,0,99));p.check(3,pc+4)
    # JALR target points forward; bit zero must be cleared.
    start=p.pc;p.li(4,start+17);pc=p.pc;p.emit(i(0x67,3,0,4,0));p.emit(i(0x13,3,0,0,99));p.check(3,pc+4)
    p.emit(0x0000000f)  # ordered memory model FENCE
    rng=random.Random(seed)
    for _ in range(180):
        a=rng.getrandbits(32);bv=rng.getrandbits(32);f3,f7,ref=rng.choice(ops)
        p.li(1,a);p.li(2,bv);p.emit(r(3,f3,1,2,f7));p.check(3,ref(a,bv))
    p.emit(0x00100073)
    rows=[p.output("main",3)]
    for name,cause,inst in [("illegal",2,0xffffffff),("mul",2,r(3,0,1,2,1)),("load_unaligned",4,i(3,3,2,0,1)),
        ("store_unaligned",6,s(2,0,1,2)),("jal_unaligned",0,j(1,2)),("ecall",11,0x00000073)]:
        p=Program();p.emit(inst);rows.append(p.output(name,cause))
    (OUT/"cases.tsv").write_text("".join(f"{n} {c} {t} {l}\n" for n,c,t,l in rows))
    print("Generated:",rows)
if __name__=="__main__":main()
