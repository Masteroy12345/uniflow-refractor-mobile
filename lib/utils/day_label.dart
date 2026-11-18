/// Libellé français d’un jour de la semaine à partir d’une valeur canonique.
String dayLabel(String day) => switch (day.toUpperCase()) {
      'LUNDI' => 'Lundi',
      'MARDI' => 'Mardi',
      'MERCREDI' => 'Mercredi',
      'JEUDI' => 'Jeudi',
      'VENDREDI' => 'Vendredi',
      'SAMEDI' => 'Samedi',
      'DIMANCHE' => 'Dimanche',
      _ => 'Autre',
    };
