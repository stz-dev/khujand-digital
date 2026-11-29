// Фигуры из дополнения к стилю (khujand-blocks-prompt.md). Формы не менялись:
// подставлены только цвета вместо CSS-переменных.
import 'dart:ui';

import '../data/models.dart';

class CategoryArt {
  const CategoryArt(this.background, this.edge, this.svg);
  final Color background;
  final Color edge;
  final String svg;
}

const categoryArt = {
  // Шестая фигура по правилам раздела 6.
  Category.space: CategoryArt(Color(0xFFCFEDEF), Color(0xFF9FD8DD), '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 200">
  <rect fill="#3FA9B5" x="56" y="66" width="110" height="82" rx="24"/>
  <rect fill="#0F6E7C" x="26" y="156" width="170" height="28" rx="14"/>
  <circle fill="#9FD8DD" cx="40" cy="62" r="26"/>
</svg>'''),
  Category.food: CategoryArt(Color(0xFFFFDDCC), Color(0xFFFFC2A1), '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 200">
  <g fill="none" stroke-width="24" stroke-linecap="round">
    <path stroke="#FFC2A1" d="M44 178 C14 146 74 122 44 90 C28 73 32 58 44 46"/>
    <path stroke="#F58A5C" d="M104 178 C74 140 138 108 104 68 C84 45 90 32 104 20"/>
    <path stroke="#B84A24" d="M164 178 C134 150 192 130 164 102 C150 87 154 76 164 66"/>
  </g>
</svg>
'''),
  Category.coffee: CategoryArt(Color(0xFFFFE9B3), Color(0xFFF7D06A), '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 200">
  <g transform="rotate(32 112 108)">
    <path fill="#C98A2E" d="M106 30 C65 30 42 66 42 108 C42 150 65 186 106 186 C70 142 140 76 106 30 Z"/>
    <path fill="#7A4B18" d="M120 30 C159 30 182 66 182 108 C182 150 159 186 120 186 C84 142 154 76 120 30 Z"/>
  </g>
  <circle fill="#F7D06A" cx="36" cy="46" r="22"/>
</svg>
'''),
  Category.friends: CategoryArt(Color(0xFFE5DEFF), Color(0xFFC6B8FF), '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 200">
  <path fill="#8E75FF" stroke="#8E75FF" stroke-width="8" stroke-linejoin="round" d="M20 180 C20 96 50 40 98 30 L110 76 C84 86 68 124 68 180 Z"/>
  <path fill="#5B3DF5" stroke="#5B3DF5" stroke-width="8" stroke-linejoin="round" d="M116 30 C160 40 186 100 186 180 L138 180 C138 128 134 96 128 76 Z"/>
  <circle fill="#C6B8FF" cx="103" cy="160" r="22"/>
</svg>
'''),
  Category.shop: CategoryArt(Color(0xFFD3F2E3), Color(0xFFA5DFC2), '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 200">
  <path fill="#1F7A55" d="M16 44 H72 V64 A28 28 0 0 1 16 64 Z"/>
  <path fill="#55BD8C" d="M76 44 H132 V64 A28 28 0 0 1 76 64 Z"/>
  <path fill="#1F7A55" d="M136 44 H192 V64 A28 28 0 0 1 136 64 Z"/>
  <path fill="#A5DFC2" d="M32 184 V143 A33 33 0 0 1 98 143 V184 Z"/>
  <rect fill="#55BD8C" x="112" y="118" width="66" height="66" rx="22"/>
</svg>
'''),
  Category.service: CategoryArt(Color(0xFFD6ECFF), Color(0xFFA9D0FA), '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 200">
  <g fill="#5E9FEB">
    <circle cx="126" cy="124" r="44"/>
    <circle cx="170" cy="124" r="20"/>
    <circle cx="157" cy="155" r="20"/>
    <circle cx="126" cy="168" r="20"/>
    <circle cx="95" cy="155" r="20"/>
    <circle cx="82" cy="124" r="20"/>
    <circle cx="95" cy="93" r="20"/>
    <circle cx="126" cy="80" r="20"/>
    <circle cx="157" cy="93" r="20"/>
  </g>
  <circle fill="#D6ECFF" cx="126" cy="124" r="22"/>
  <g fill="#2459B0">
    <circle cx="52" cy="52" r="24"/>
    <circle cx="76" cy="52" r="11"/>
    <circle cx="69" cy="69" r="11"/>
    <circle cx="52" cy="76" r="11"/>
    <circle cx="35" cy="69" r="11"/>
    <circle cx="28" cy="52" r="11"/>
    <circle cx="35" cy="35" r="11"/>
    <circle cx="52" cy="28" r="11"/>
    <circle cx="69" cy="35" r="11"/>
  </g>
  <circle fill="#D6ECFF" cx="52" cy="52" r="11"/>
</svg>
'''),
};
