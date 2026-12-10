import sys,os
_HERE=os.path.dirname(os.path.abspath(__file__))
R=os.path.dirname(_HERE)
sys.path.insert(0,_HERE)
from frame_lib import *
pal=dict(bg1=(20,28,33),bg2=(84,110,122),accent=(255,179,0),fg=(255,255,255),fg2=(226,234,238))
B=f'{R}/assets/fonts/almarai/Almarai-ExtraBold.ttf'; Rg=f'{R}/assets/fonts/almarai/Almarai-Regular.ttf'
LB=f'{R}/assets/fonts/ubuntu/Ubuntu-Bold.ttf'; LR=f'{R}/assets/fonts/ubuntu/Ubuntu-Regular.ttf'
S=f'{R}/test/screenshots'
files=['01_home','02_quiz_answered','06_series7_options','04_exam','07_practice','05_stats','09_search','08_dark_quiz']
caps={
'en-US':[('Know where you stand','Question bank progress at a glance'),('See the answer, learn why','An explanation on every question'),('Series 7 questions','Options, bonds, suitability and more'),('Timed mock exams','Practice like the real test'),('Practice your way','Random, missed and saved questions'),('Track your accuracy','Category by category'),('Search any topic','Find a question fast'),('Dark theme','Comfortable for night study')],
'tr-TR':[('Seviyeni gör','Soru bankası ilerlemen bir bakışta'),('Cevabı gör, nedenini öğren','Her soruda açıklama'),('Series 7 soruları','Opsiyonlar, tahviller, uygunluk ve daha fazlası'),('Süreli deneme sınavları','Gerçek sınav gibi çalış'),('Kendi yönteminle çalış','Rastgele, yanlış ve kayıtlı sorular'),('Doğruluğunu takip et','Kategori kategori'),('Her konuyu ara','Soruyu hızlıca bul'),('Koyu tema','Gece çalışmak için rahat')],
'ar':[('اعرف مستواك','تقدمك في بنك الأسئلة بنظرة'),('اعرف الإجابة وافهم السبب','شرح لكل سؤال'),('أسئلة Series 7','الخيارات والسندات والملاءمة وغيرها'),('اختبارات تجريبية موقوتة','تدرب كأنه الامتحان الحقيقي'),('تدرب بطريقتك','أسئلة عشوائية ومخطئة ومحفوظة'),('تابع دقتك','فئة بفئة'),('ابحث في أي موضوع','صل إلى السؤال بسرعة'),('الوضع الداكن','مريح للدراسة ليلاً')]}
ft={'en-US':('Series 7, 63 & SIE Prep','Explained questions and timed mock exams'),'tr-TR':('Series 7, 63 ve SIE Hazırlık','Açıklamalı sorular ve süreli denemeler'),'ar':('تحضير Series 7 و63 وSIE','أسئلة بالشرح واختبارات تجريبية موقوتة')}
for loc in ('en-US','ar','tr-TR'):
    rtl=loc=='ar'; od=f'{R}/fastlane/metadata/android/{loc}/images'
    if os.path.isdir(od+'/phoneScreenshots'):
        for f in os.listdir(od+'/phoneScreenshots'):
            if '_' in f: os.remove(od+'/phoneScreenshots/'+f)
    os.makedirs(od+'/phoneScreenshots',exist_ok=True)
    src=f'{S}/ar' if loc=='ar' else S
    for i,(f,(t,s)) in enumerate(zip(files,caps[loc]),1):
        frame(f'{src}/{f}.png',t,s,f'{od}/phoneScreenshots/{i:02d}.png',pal,B if rtl else LB,Rg if rtl else LR,rtl=rtl,lang='ar' if rtl else None,crop_top=0)
    feature(f'{R}/assets/icon/icon.png',ft[loc][0],ft[loc][1],[f'{src}/01_home.png',f'{src}/02_quiz_answered.png'],f'{od}/featureGraphic.png',pal,B if rtl else LB,Rg if rtl else LR,rtl=rtl,lang='ar' if rtl else None)
