/// Tort House buyurtmaga tayyorlagan haqiqiy tortlar: maxsus tort uchun namuna.
class CakeSample {
  const CakeSample(this.image, this.name);

  final String image;
  final String name;

  String get asset => 'assets/cakes/$image.webp';

  /// Saytdagi rasmi: Telegram xabarida admin qaysi tort ekanini ko‘radi.
  String get url => 'https://tort-house-uz.netlify.app/images/th/$image.jpg';
}

const cakeGallery = [
  CakeSample('birthday-crown', 'Tug‘ilgan kun torti'),
  CakeSample('berry-bow-2', 'Rezavorli tort'),
  CakeSample('wedding-monogram', 'To‘y torti'),
  CakeSample('fotiha-rings', 'Fotiha torti'),
  CakeSample('football', 'Futbol torti'),
  CakeSample('princess-cake-1', 'Malika torti'),
  CakeSample('kids-car', 'Mashina torti'),
  CakeSample('pink-roses', 'Atirgulli tort'),
  CakeSample('chocolate-nut', 'Shokoladli yong‘oqli tort'),
  CakeSample('heart-bento', 'Yurakcha bento'),
  CakeSample('flowers-pink-drip', 'Gulli pushti tort'),
  CakeSample('honey-cake-2', '«Skazka» torti'),
  CakeSample('monogram-s', 'Monogrammali tort'),
  CakeSample('fruit-bow', 'Mevali tort'),
  CakeSample('chocolate-gold', 'Shokoladli bayram torti'),
  CakeSample('charlotte-ribbon', 'Sharlotka tort'),
  CakeSample('strawberry-square', 'Qulupnayli shokoladli tort'),
  CakeSample('bento-pink-bow', 'Bento tort'),
  CakeSample('bento-box-flowers-2', 'Yozuvli bento'),
  CakeSample('cafe-mood-2', 'Bahoriy tort'),
];
