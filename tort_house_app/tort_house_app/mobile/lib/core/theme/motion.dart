import 'package:flutter/animation.dart';

abstract final class Motion {
  static const ease = Curves.ease;
  static const easeOut = Curves.easeOut;
  static const slide = Cubic(0.65, 0, 0.25, 1);
  static const sheet = Cubic(0.2, 0.85, 0.25, 1);

  static const pressScaleDuration = Duration(milliseconds: 120);
  static const routeDuration = Duration(milliseconds: 300);
  static const routeCurve = ease;
  static const routeOffset = 12.0;

  static const splashBlank = Duration(milliseconds: 300);
  static const splashIconStart = Duration(milliseconds: 300);
  static const splashIconDuration = Duration(milliseconds: 900);
  static const splashWordmarkStart = Duration(milliseconds: 900);
  static const splashWordmarkDuration = Duration(milliseconds: 900);
  static const splashTaglineStart = Duration(milliseconds: 1600);
  static const splashTaglineDuration = Duration(milliseconds: 1000);
  static const splashHold = Duration(milliseconds: 400);
  static const splashLogoFade = Duration(milliseconds: 350);
  static const splashDotPop = Duration(milliseconds: 300);
  static const splashExpand = Duration(milliseconds: 1000);
  static const splashRing = Duration(milliseconds: 1300);
  static const splashRevealStart = Duration(milliseconds: 3000);
  static const splashPreloadTimeout = Duration(milliseconds: 5000);
  static const splashReducedMotionHold = Duration(milliseconds: 600);
  static const splashReducedMotionFade = Duration(milliseconds: 300);
  static const splashEaseOutSoft = Cubic(0.2, 0.8, 0.2, 1);
  static const splashSlide = Cubic(0.65, 0, 0.25, 1);
  static const splashBackOutC1 = 1.9;
  static const splashIconWidth = 120.0;
  static const splashIconHeight = 104.4;
  static const splashWordmarkWidth = 236.0;
  static const splashWordmarkHeight = 33.1;
  static const splashTaglineWidth = 150.0;
  static const splashTaglineHeight = 38.8;
  static const splashIconWordmarkGap = 20.0;
  static const splashWordmarkTaglineGap = 12.0;
  static const splashIconRise = 18.0;
  static const splashWordmarkRise = 10.0;
  static const splashIconStartScale = 0.93;
  static const splashDotRadius = 14.0;
  static const splashRingWidth = 2.0;
  static const splashCornerPadding = 24.0;
  static const splashRingFadeStart = 0.55;
  static const splashRingFadeDuration = 0.35;

  static const heroAutoAdvance = Duration(milliseconds: 5000);
  static const heroCrossfadeDuration = Duration(milliseconds: 1000);
  static const heroZoomDuration = Duration(milliseconds: 5500);
  static const heroZoomCurve = easeOut;
  static const heroTextDuration = Duration(milliseconds: 550);
  static const heroTextDelay = Duration(milliseconds: 300);
  static const heroDotDuration = Duration(milliseconds: 450);
  static const heroDotOpacityDuration = Duration(milliseconds: 350);
  static const heroDotCurve = slide;

  static const bottomSheetDuration = Duration(milliseconds: 420);
  static const bottomSheetReverseDuration = Duration(milliseconds: 150);
  static const bottomSheetBackdropDuration = Duration(milliseconds: 200);
  static const bottomSheetCurve = sheet;
  static const toastEnterDuration = Duration(milliseconds: 200);
  static const toastVisibleDuration = Duration(milliseconds: 1600);

  static const chipSelectionDuration = Duration(milliseconds: 300);
  static const chipIndicatorDuration = Duration(milliseconds: 500);
  static const chipScrollDuration = Duration(milliseconds: 350);
  static const gridSwapDuration = Duration(milliseconds: 400);
  static const navIndicatorDuration = Duration(milliseconds: 500);
  static const navIndicatorCurve = slide;
  static const navLabelDuration = Duration(milliseconds: 450);
  static const navLabelFadeDuration = Duration(milliseconds: 250);
  static const navLabelDelay = Duration(milliseconds: 140);
  static const navLabelFadeDelay = Duration(milliseconds: 180);

  static const photoFlightDuration = Duration(milliseconds: 420);
  static const photoReturnDuration = Duration(milliseconds: 340);
  static const cartFlightDuration = Duration(milliseconds: 620);
  static const cartFlightCurve = Cubic(0.45, 0.05, 0.55, 0.95);
  static const sizeCurve = Cubic(0.35, 0.1, 0.45, 1);
  static const popDuration = Duration(milliseconds: 420);
  static const countDuration = Duration(milliseconds: 260);
  static const moneyDuration = Duration(milliseconds: 420);
  static const shimmerDuration = Duration(milliseconds: 1300);
  static const celebrationDuration = Duration(milliseconds: 2600);
  static const welcomeDuration = Duration(milliseconds: 900);
  static const pulseDuration = Duration(milliseconds: 1500);
  static const orderStatusStepDuration = Duration(milliseconds: 2500);
}
