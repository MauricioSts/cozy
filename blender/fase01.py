# Modela, assa e exporta as pecas da fase 1.  uso: blender -b -t 8 -P blender/fase01.py -- [nome ...]
import os,sys;sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
SO=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
import forno,comida,casa,lancheira,cozinha
forno.roda(SO)
