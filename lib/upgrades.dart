class UpgradeDef {
  final String id;
  final String emoji;
  final String name;
  final String desc;
  final int maxLevel;

  const UpgradeDef(this.id, this.emoji, this.name, this.desc, this.maxLevel);
}

/// تعزيز احتياطي يظهر فقط إذا لم يتبقَّ ما يكفي من التعزيزات.
const UpgradeDef kHealDef = UpgradeDef(
  'heal',
  '🩹',
  'إسعاف',
  'استعد 50% من صحتك القصوى',
  0,
);

const List<UpgradeDef> kUpgrades = [
  UpgradeDef('dmg', '💥', 'قوة الهجوم', '+20% ضرر لكل رصاصة', 6),
  UpgradeDef('rate', '⚡', 'إطلاق سريع', '+18% سرعة إطلاق النار', 6),
  UpgradeDef('multi', '🔱', 'رصاصة إضافية', '+1 رصاصة في كل طلقة', 3),
  UpgradeDef('pierce', '🗡️', 'رصاص نافذ', 'تخترق الرصاصة عدوًا إضافيًا', 4),
  UpgradeDef('speed', '👟', 'أقدام خفيفة', '+10% سرعة الحركة', 5),
  UpgradeDef('hp', '❤️', 'قلب قوي', '+30 صحة قصوى مع شفاء 30', 5),
  UpgradeDef('regen', '💚', 'تجدد', '+1 صحة كل ثانية', 4),
  UpgradeDef('crit', '🎯', 'ضربة حرجة', '+12% فرصة ضرر مضاعف', 5),
  UpgradeDef('range', '🏹', 'مدى أبعد', '+20% مدى الرصاص', 4),
  UpgradeDef('bspeed', '🚀', 'رصاص سريع', '+20% سرعة الرصاص', 3),
  UpgradeDef('vamp', '🧛', 'مصّ الحياة', '+1 صحة عند كل قتل', 4),
  UpgradeDef('boom', '💣', 'رصاص متفجر', 'انفجار يضرر الأعداء حول الهدف', 4),
  UpgradeDef('armor', '🛡️', 'درع', '-10% من الضرر الذي تتلقاه', 4),
  // ---- تعزيزات سحرية ----
  UpgradeDef('lightning', '🌩️', 'صاعقة', 'صواعق تضرب أعداء عشوائيين من حولك', 5),
  UpgradeDef('aura', '🔥', 'هالة النار', 'حلقة نار تحرق كل من يقترب منك', 5),
  UpgradeDef('meteor', '☄️', 'نيزك', 'نيازك تسقط على الأعداء وتنفجر', 5),
  UpgradeDef('orbs', '🔮', 'كرات سحرية', 'كرات تدور حولك وتصدّ الرصاص', 5),
  UpgradeDef('frost', '❄️', 'عاصفة جليد', 'موجة صقيع تُبطئ الأعداء وتضرّهم', 5),
  UpgradeDef('shield', '✨', 'درع سحري', 'يمتص ضربات ويتجدد تلقائيًا', 4),
  UpgradeDef('homing', '🧿', 'رصاص موجّه', 'الرصاص يلاحق الأعداء القريبين', 3),
];