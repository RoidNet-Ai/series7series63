# -*- coding: utf-8 -*-
"""The store set's copy, in one place.

Moved here from tool/make_store_images.py, which drew the frames but kept the
captions in dicts beside its drawing code: copy a gate cannot read. The
compositor now reads this file and the copy gates run before a frame is drawn.

Captions state only verifiable facts. No price, no free claim, no ranking
claim: the tier belongs in the listing text, where a reader can check it.
"""

# Per locale, one (title, subtitle) per frame.
CAPTIONS = {'en-US': [('Know where you stand', 'Question bank progress at a glance'),
           ('See the answer, learn why', 'An explanation on every question'),
           ('Series 7 questions', 'Options, bonds, suitability and more'),
           ('Timed mock exams', 'Practice like the real test'),
           ('Practice your way', 'Random, missed and saved questions'),
           ('Track your accuracy', 'Category by category'),
           ('Search any topic', 'Find a question fast'),
           ('Dark theme', 'Comfortable for night study')],
 'ar': [('اعرف مستواك', 'تقدمك في بنك الأسئلة بنظرة'),
        ('اعرف الإجابة وافهم السبب', 'شرح لكل سؤال'),
        ('أسئلة Series 7', 'الخيارات والسندات والملاءمة وغيرها'),
        ('اختبارات تجريبية موقوتة', 'تدرب كأنه الامتحان الحقيقي'),
        ('تدرب بطريقتك', 'أسئلة عشوائية ومخطئة ومحفوظة'),
        ('تابع دقتك', 'فئة بفئة'),
        ('ابحث في أي موضوع', 'صل إلى السؤال بسرعة'),
        ('الوضع الداكن', 'مريح للدراسة ليلاً')]}

# The feature graphic's two lines, per locale.
FEATURE = {'en-US': ('Series 7, 63 & SIE Prep',
           'Explained questions and timed mock exams'),
 'ar': ('تحضير Series 7 و63 وSIE', 'أسئلة بالشرح واختبارات تجريبية موقوتة')}


def as_frames():
    """The copy in the shape sheet.gates.no_price_claims reads."""
    frames = []
    for lang, caps in CAPTIONS.items():
        for title, sub in caps:
            frames.append({"lang": lang, "pill": "", "sub": sub,
                           "lines": [[(title, True)]]})
        t, s = FEATURE[lang]
        frames.append({"lang": lang, "pill": "", "sub": s, "lines": [[(t, True)]]})
    return frames


def as_brand():
    """No brand block: this set's header art is not made by the compositor."""
    return {"brand": {}}
