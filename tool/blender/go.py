import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import importlib,kit,time
st,what,res,smp=sys.argv[1],sys.argv[2],int(sys.argv[3]),int(sys.argv[4])
m=importlib.import_module(st)
for w in what.split(','):
    kit.reset(); getattr(m,w)(); t=time.time(); kit.render(os.path.join(os.path.dirname(os.path.abspath(__file__)),f'{st}_{w}.png'),res,smp,scale=5.3,mid=1.55); print(st,w,round(time.time()-t))
