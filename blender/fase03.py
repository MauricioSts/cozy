# Modela, assa e exporta as pecas da fase 3.  uso: blender -b -t 8 -P blender/fase03.py -- [nome ...]
import os,sys;sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
SO=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
import forno,comida3
forno.P={k:v for k,v in forno.P.items()if v[0].__module__=='comida3'} # comida.py entra so pelas receitas
forno.roda(SO)
