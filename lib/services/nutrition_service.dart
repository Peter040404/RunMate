class NutritionService {
  String getAdvice(double distanceKm, double calories) {
    if (distanceKm < 3) {
      return 'For short runs, focus on hydration and a light balanced meal with carbohydrates and protein.';
    } else if (distanceKm < 8) {
      return 'For moderate runs, drink enough water and take a recovery meal with rice, eggs, chicken, or fruit.';
    } else {
      return 'For longer runs, prioritize hydration, carbohydrates for energy recovery, and protein for muscle repair.';
    }
  }
}
