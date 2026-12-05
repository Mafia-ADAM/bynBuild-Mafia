class UpgradeDef {
  final String id;
  final String emoji;
  final String name;
  final String desc;
  final int maxLevel;

  const UpgradeDef(this.id, this.emoji, this.name, this.desc, this.maxLevel);
}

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
  // التعزيزات السحرية الجديدة
  UpgradeDef('lightning', '🌩️', 'صاعقة', 'تضرب الأعداء القريبين بالبرق تلقائيًا', 5),
  UpgradeDef('aura', '🔥', 'هالة حارقة', 'دائرة نار تحرق كل عدو يقترب منك', 5),
  UpgradeDef('meteor', '☄️', 'نيازك', 'تسقط نيازك مدمرة حولك دوريًا', 5),
  UpgradeDef('orbs', '🔮', 'كرات طاقة', '+1 كرة سحرية تدور وتدافع عنك', 4),
  UpgradeDef('frost', '❄️', 'موجة صقيع', 'تُجمّد وتُبطئ حركة الأعداء حولك', 4),
  UpgradeDef('shieldMax', '💠', 'درع سحري', '+1 شحنة حماية تمنع الضرر وتتجدد', 3),
  UpgradeDef('homing', '🧲', 'تتبع سحري', 'يجعل رصاصك ينحني ليتتبع الأعداء', 3),
];
