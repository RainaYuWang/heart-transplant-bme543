"""Plot observed endpoint retracing ranges; these are not confidence intervals."""
from pathlib import Path
import argparse,json,csv,re
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.lines import Line2D
from openpyxl import load_workbook
p=argparse.ArgumentParser(); p.add_argument('measurements',type=Path); p.add_argument('workbook',type=Path); p.add_argument('--output',type=Path,default=Path('.')); args=p.parse_args()
records=json.loads(args.measurements.read_text()); args.output.mkdir(parents=True,exist_ok=True)
rates={}; current=''
sheet=load_workbook(args.workbook,data_only=True)['Dataset Info']
for row in sheet.iter_rows(min_row=2):
 if row[0].value: current=str(row[0].value).lower()
 if current=='p045':
  m=re.search(r'(\d+)\s*mo',str(row[3].value),re.I)
  if m: rates[m[1]+'mo']=float(row[2].value)
colors=['#0072B2','#D55E00','#009E73','#555555']
for use_time in (True,False):
 fig,axs=plt.subplots(2,2,figsize=(10,8),sharey=True)
 fig.subplots_adjust(left=.09,right=.98,bottom=.22,top=.91,hspace=.40,wspace=.13)
 for ax,r,color in zip(axs.flat,records,colors):
  frames=np.asarray(r['frames']); relative=(frames-frames[0])
  if use_time and r['study'] in rates:
   x=relative/rates[r['study']]; xlabel='Elapsed time from selected first frame (s)'
  else: x=relative/relative[-1]*100; xlabel='Selected interval (%)'
  ax.plot(x,r['curve'],'-o',color=color,lw=1.4,ms=3)
  ends=[x[0],x[-1]]
  for at,old,new in zip(ends,r['original_first_last'],r['redraw_first_last']):
   ax.plot([at,at],[min(old,new),max(old,new)],color='black',lw=1.5,zorder=4)
   cap=(x[-1]-x[0])*.015
   ax.plot([at-cap,at+cap],[old,old],color='black',lw=1.3,zorder=4)
   ax.plot(at,new,'D',mfc='white',mec='#222222',ms=5,zorder=5)
  title=r['study'].replace('mo',' months') if r['study']!='NHP002' else 'NHP002 reference'
  if use_time and r['study']=='NHP002': title+=' (timing unavailable)'
  ax.set(title=title,xlabel=xlabel,ylim=(8,28))
  ax.grid(alpha=.22); ax.spines[['top','right']].set_visible(False)
 for ax in axs[:,0]: ax.set_ylabel('Thickness (mm)')
 fig.suptitle('Original curves with independent endpoint retracing',fontsize=14)
 handles=[Line2D([0],[0],color='#666666',marker='o',ms=3,label='Original curve'),Line2D([0],[0],color='black',marker='|',linestyle='none',ms=13,label='Span between two observed endpoint measurements'),Line2D([0],[0],color='#222222',marker='D',mfc='white',linestyle='none',ms=5,label='Independent endpoint redraw (last frame drawn first)')]
 fig.legend(handles=handles,loc='lower center',bbox_to_anchor=(.5,.083),fontsize=9,ncol=1,frameon=False)
 note='Spans are observed original/redraw differences, not confidence intervals or corrected values.\n11-month audit matched to an earlier upload by frame IDs and original endpoint values. Spatial calibration remains assumed.'
 if use_time: note+='\nTime uses workbook rates (29, 21, 34 frames/s); complete-cycle coverage is unconfirmed. NHP002 retains a percentage axis.'
 fig.text(.09,.018,note,fontsize=7.5,color='#444444',linespacing=1.4)
 name='endpoint_review_time' if use_time else 'endpoint_review_percent'
 fig.savefig(args.output/(name+'.png'),dpi=220); fig.savefig(args.output/(name+'.pdf')); plt.close(fig)
with (args.output/'endpoint_values.csv').open('w',newline='') as f:
 w=csv.writer(f); w.writerow(['Study','Endpoint','OriginalFrame','ElapsedTime_s_if_known','SelectedInterval_percent','Original_mm','Redraw_mm','OriginalMinusRedraw_mm'])
 for r in records:
  for i,endpoint in enumerate(['First','Last']):
   frame=r['frames'][0 if i==0 else -1]; t=(frame-r['frames'][0])/rates[r['study']] if r['study'] in rates else ''
   old=r['original_first_last'][i]; new=r['redraw_first_last'][i]
   w.writerow([r['study'],endpoint,frame,t,100*i,old,new,old-new])
