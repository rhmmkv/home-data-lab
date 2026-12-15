"""Графики для слайдов (slides.pdf): выручка по месяцам с долей видеокарт и прогноз на март.

Запуск из analysis/forecast: python slides_charts.py. Читает mart.daily_category и rees46.events
ролью analyst через SSH-туннель; сохраняет figures/slides_months.png и figures/slides_march.png.
"""
import pandas as pd, matplotlib.pyplot as plt, warnings
from matplotlib import rcParams
from sqlalchemy import create_engine
from statsmodels.tsa.holtwinters import ExponentialSmoothing
warnings.filterwarnings('ignore')
D='figures/slides_'  # запуск из analysis/forecast
DARK='#14213D'; MUTED='#5B6577'; ACC='#D9691E'; BLUE='#3E6FA8'; GRID='#D9D6CC'; BG='#F7F6F2'
rcParams.update({'font.size':20,'axes.edgecolor':GRID,'axes.labelcolor':MUTED,'xtick.color':MUTED,'ytick.color':MUTED,'figure.facecolor':BG,'axes.facecolor':BG,'savefig.facecolor':BG})
eng=create_engine("postgresql+psycopg://analyst@127.0.0.1:15432/home_data_lab")
dc=pd.read_sql("select * from mart.daily_category",eng); dc['day']=pd.to_datetime(dc['day']); dc['revenue']=dc.revenue.astype(float)
vc=pd.read_sql("""select date_trunc('month',event_time)::date m, sum(price)::float rev from (select distinct * from rees46.events where event_type='purchase' and category_code='computers.components.videocards') e group by 1 order by 1""",eng)
mon=dc.groupby(dc.day.dt.to_period('M')).revenue.sum()
vc['m']=pd.to_datetime(vc.m).dt.to_period('M'); vcs=vc.set_index('m').rev.reindex(mon.index,fill_value=0)
other=mon-vcs
print((vcs/mon).round(3).to_dict()); print(mon.round(0).to_dict())
labels=['сен*','окт','ноя','дек','янв','фев']
fig,ax=plt.subplots(figsize=(10,6.4))
ax.bar(labels,other/1e6,color='#B9C3D3',label='остальные товары',width=.62)
ax.bar(labels,vcs/1e6,bottom=other/1e6,color=ACC,label='видеокарты',width=.62)
for i,(t,v) in enumerate(zip(mon,vcs)):
    ax.text(i,t/1e6+.03,f'{t/1e6:.2f}'.replace('.',','),ha='center',va='bottom',color=DARK,fontsize=20,fontweight='bold')
ax.set_ylim(0,1.75); ax.set_ylabel('выручка за месяц, млн'); ax.yaxis.set_major_formatter(plt.FuncFormatter(lambda x,_:f'{x:.1f}'.replace('.',',')))
ax.spines[['top','right']].set_visible(False); ax.grid(axis='y',color=GRID); ax.set_axisbelow(True)
ax.legend(loc='upper left',frameon=False)
fig.tight_layout(); fig.savefig(D+'months.png',dpi=150)
rev=dc.groupby('day').revenue.sum().asfreq('D')
m=ExponentialSmoothing(rev['2020-09-25':],seasonal='add',seasonal_periods=7).fit(); f=m.forecast(31)
print(round(f.sum()),round(f.mean()))
fig,ax=plt.subplots(figsize=(16,6.2))
ax.plot(rev['2021-01-04':],color='#8A93A3',lw=2,label='факт')
ax.plot(f,color=ACC,lw=3.5,label='прогноз на март')
ax.axvline(pd.Timestamp('2021-03-01'),color=MUTED,ls='--',lw=1.2)
ax.hlines(rev['2021-02-01':].mean(),pd.Timestamp('2021-02-01'),pd.Timestamp('2021-02-28'),color=BLUE,lw=2.5,ls=':',label='среднее за февраль')
ax.yaxis.set_major_formatter(plt.FuncFormatter(lambda x,_:f'{x/1000:.0f} тыс.'))
import matplotlib.dates as md
ax.xaxis.set_major_locator(md.MonthLocator()); ax.xaxis.set_minor_locator(md.WeekdayLocator(byweekday=0))
ax.xaxis.set_major_formatter(plt.FuncFormatter(lambda x,_:['','янв','фев','мар','апр'][md.num2date(x).month] if md.num2date(x).month<5 else ''))
ax.set_ylim(25000,70000)
ax.spines[['top','right']].set_visible(False); ax.grid(axis='y',color=GRID); ax.legend(loc='upper right',frameon=False,ncol=3)
fig.tight_layout(); fig.savefig(D+'march.png',dpi=150)
