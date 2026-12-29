# Modela, assa e exporta as pecas da fase 7.  uso: blender -b -t 8 -P blender/fase07.py -- [nome ...]
import sys,os;sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
SO=sys.argv[sys.argv.index('--')+1:]if '--' in sys.argv else[];sys.argv=sys.argv[:1]
import forno,comida7,lata
forno.P={k:v for k,v in forno.P.items()if v[0].__module__ in('comida7','lata')}
forno.roda(SO)
