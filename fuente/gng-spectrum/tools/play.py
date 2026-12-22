import sys; import os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from gngmachine import GnG
R,L,D,U,F1,F2=1,2,4,8,16,32
def start_game(g, boot=600):
    for f in range(boot): g.run_frame()
    g.press(0,0x40); [g.run_frame() for _ in range(5)]; g.press(0,0x40,False)
    [g.run_frame() for _ in range(60)]
    g.press(0,0x01); [g.run_frame() for _ in range(5)]; g.press(0,0x01,False); [g.run_frame() for _ in range(5)]
def hold(g, mask, n, down=True):
    g.inputs[1]=0xFF & ~mask
    for _ in range(n): g.run_frame()
    g.inputs[1]=0xFF
