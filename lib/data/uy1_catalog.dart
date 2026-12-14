/// Référentiel officiel de l'Université de Yaoundé I (UY1) :
/// 7 établissements (FS, FALSH, FMSB, FSE, ENSPY, ENS, IUT Bois Mbalmayo),
/// leurs filières / programmes officiels et leurs niveaux LMD.
class Uy1Program {
  const Uy1Program({required this.id, required this.name, required this.levels});
  final String id;
  final String name;
  final List<String> levels;
}

class Uy1Faculty {
  const Uy1Faculty({required this.id, required this.name, required this.programs});
  final String id;
  final String name;
  final List<Uy1Program> programs;
}

class Uy1University {
  const Uy1University({required this.id, required this.name, required this.faculties});
  final String id;
  final String name;
  final List<Uy1Faculty> faculties;
}

const _lmdFull = ['L1', 'L2', 'L3', 'M1', 'M2', 'D1', 'D2', 'D3'];
const _lToM2 = ['L1', 'L2', 'L3', 'M1', 'M2'];
const _licenceOnly = ['L1', 'L2', 'L3'];
const _masterOnly = ['M1', 'M2'];
const _l2ToD3 = ['L2', 'L3', 'M1', 'M2', 'D1', 'D2', 'D3'];

const List<Uy1University> campusUniversities = [
  Uy1University(
    id: 'uy1',
    name: 'Université de Yaoundé I',
    faculties: [
      Uy1Faculty(
        id: 'fs',
        name: 'Faculté des Sciences (FS)',
        programs: [
          Uy1Program(id: 'ICT4D', name: 'ICT4D — TIC pour le Développement (Licence Pro)', levels: _licenceOnly),
          Uy1Program(id: 'SIGL', name: 'SIGL — Systèmes d’Information & Génie Logiciel (Master Pro)', levels: _masterOnly),
          Uy1Program(id: 'INF', name: 'Informatique (Fondamentale)', levels: _lmdFull),
          Uy1Program(id: 'MAT', name: 'Mathématiques', levels: _lmdFull),
          Uy1Program(id: 'PHY', name: 'Physique', levels: _lmdFull),
          Uy1Program(id: 'CHM', name: 'Chimie (Organique & Inorganique)', levels: _lmdFull),
          Uy1Program(id: 'BIOS', name: 'Biosciences (Tronc commun)', levels: _licenceOnly),
          Uy1Program(id: 'BCH', name: 'Biochimie', levels: _l2ToD3),
          Uy1Program(id: 'BOA', name: 'Biologie et Physiologie Animales', levels: _l2ToD3),
          Uy1Program(id: 'BOV', name: 'Biologie et Physiologie Végétales', levels: _l2ToD3),
          Uy1Program(id: 'MCB', name: 'Microbiologie', levels: _l2ToD3),
          Uy1Program(id: 'STU', name: 'Sciences de la Terre et de l’Univers (Géologie)', levels: _lmdFull),
          Uy1Program(id: 'ENR', name: 'Énergies Renouvelables', levels: _licenceOnly),
        ],
      ),
      Uy1Faculty(
        id: 'falsh',
        name: 'Faculté des Arts, Lettres et Sciences Humaines (FALSH)',
        programs: [
          Uy1Program(id: 'ANG', name: 'Anglais et Études Anglophones', levels: _lmdFull),
          Uy1Program(id: 'LMF', name: 'Lettres Modernes Françaises', levels: _lmdFull),
          Uy1Program(id: 'BIL', name: 'Lettres Bilingues', levels: _lToM2),
          Uy1Program(id: 'ALL', name: 'Allemand', levels: _lToM2),
          Uy1Program(id: 'ESP', name: 'Espagnol', levels: _lToM2),
          Uy1Program(id: 'HIS', name: 'Histoire', levels: _lmdFull),
          Uy1Program(id: 'GEO', name: 'Géographie', levels: _lmdFull),
          Uy1Program(id: 'SOC', name: 'Sociologie', levels: _lmdFull),
          Uy1Program(id: 'ANT', name: 'Anthropologie', levels: _lmdFull),
          Uy1Program(id: 'PHI', name: 'Philosophie', levels: _lmdFull),
          Uy1Program(id: 'PSY', name: 'Psychologie', levels: _lmdFull),
          Uy1Program(id: 'ART', name: 'Arts et Archéologie', levels: _lToM2),
          Uy1Program(id: 'AGP', name: 'Archéologie et Gestion du Patrimoine', levels: _lToM2),
          Uy1Program(id: 'APH', name: 'Arts Plastiques et Histoire de l’Art', levels: _lToM2),
          Uy1Program(id: 'ASC', name: 'Arts du Spectacle et Cinématographie', levels: _lToM2),
          Uy1Program(id: 'LLA', name: 'Langues et Littératures Africaines', levels: _lToM2),
          Uy1Program(id: 'LAL', name: 'Langues Africaines et Linguistique', levels: _lToM2),
          Uy1Program(id: 'LCC', name: 'Langues et Cultures Camerounaises', levels: _lToM2),
          Uy1Program(id: 'LCA', name: 'Littératures et Civilisations Africaines', levels: _lToM2),
          Uy1Program(id: 'SDL', name: 'Sciences du Langage', levels: _lmdFull),
          Uy1Program(id: 'COM', name: 'Information et Communication', levels: _lToM2),
        ],
      ),
      Uy1Faculty(
        id: 'fmsb',
        name: 'Faculté de Médecine et des Sciences Biomédicales (FMSB)',
        programs: [
          Uy1Program(id: 'MED', name: 'Médecine Générale', levels: ['L1', 'L2', 'L3', 'M1', 'M2', 'D1', 'D2']),
          Uy1Program(id: 'PHA', name: 'Pharmacie', levels: ['L1', 'L2', 'L3', 'M1', 'M2', 'D1']),
          Uy1Program(id: 'ODO', name: 'Odontostomatologie (Chirurgie Dentaire)', levels: ['L1', 'L2', 'L3', 'M1', 'M2', 'D1']),
          Uy1Program(id: 'SBM', name: 'Sciences Biomédicales', levels: _lToM2),
          Uy1Program(id: 'SPU', name: 'Santé Publique', levels: _masterOnly),
        ],
      ),
      Uy1Faculty(
        id: 'fse',
        name: 'Faculté des Sciences de l’Éducation (FSE)',
        programs: [
          Uy1Program(id: 'SED', name: 'Sciences de l’Éducation', levels: _lmdFull),
          Uy1Program(id: 'CUR', name: 'Curricula et Évaluation', levels: _lToM2),
          Uy1Program(id: 'MEDU', name: 'Management de l’Éducation', levels: _lToM2),
          Uy1Program(id: 'DID', name: 'Didactique des Disciplines', levels: _lToM2),
          Uy1Program(id: 'ORI', name: 'Orientation Scolaire et Professionnelle', levels: _lToM2),
          Uy1Program(id: 'EFE', name: 'Enseignements Fondamentaux en Éducation', levels: _masterOnly),
          Uy1Program(id: 'EDS', name: 'Éducation Spécialisée', levels: _masterOnly),
        ],
      ),
      Uy1Faculty(
        id: 'enspy',
        name: 'École Nationale Supérieure Polytechnique de Yaoundé (ENSPY)',
        programs: [
          Uy1Program(id: 'GI', name: 'Génie Informatique', levels: _lToM2),
          Uy1Program(id: 'GTEL', name: 'Génie des Télécommunications', levels: _lToM2),
          Uy1Program(id: 'GC', name: 'Génie Civil', levels: _lToM2),
          Uy1Program(id: 'GE', name: 'Génie Électrique', levels: _lToM2),
          Uy1Program(id: 'GM', name: 'Génie Mécanique', levels: _lToM2),
          Uy1Program(id: 'GIND', name: 'Génie Industriel', levels: _lToM2),
          Uy1Program(id: 'AHN', name: 'Arts et Humanités Numériques', levels: _lToM2),
          Uy1Program(id: 'MSP', name: 'Mathématiques et Sciences Physiques', levels: _lToM2),
        ],
      ),
      Uy1Faculty(
        id: 'ens',
        name: 'École Normale Supérieure de Yaoundé (ENS)',
        programs: [
          Uy1Program(id: 'ENS-INF', name: 'Informatique (DIPES)', levels: _lToM2),
          Uy1Program(id: 'ENS-MAT', name: 'Mathématiques (DIPES)', levels: _lToM2),
          Uy1Program(id: 'ENS-PHY', name: 'Physique (DIPES)', levels: _lToM2),
          Uy1Program(id: 'ENS-CHM', name: 'Chimie (DIPES)', levels: _lToM2),
          Uy1Program(id: 'ENS-BIO', name: 'Biologie (DIPES)', levels: _lToM2),
          Uy1Program(id: 'ENS-BIL', name: 'Lettres Bilingues (DIPES)', levels: _lToM2),
          Uy1Program(id: 'ENS-LMF', name: 'Lettres Modernes Françaises (DIPES)', levels: _lToM2),
          Uy1Program(id: 'ENS-ANG', name: 'Lettres Modernes Anglaises (DIPES)', levels: _lToM2),
          Uy1Program(id: 'ENS-HIS', name: 'Histoire (DIPES)', levels: _lToM2),
          Uy1Program(id: 'ENS-GEO', name: 'Géographie (DIPES)', levels: _lToM2),
          Uy1Program(id: 'ENS-PHI', name: 'Philosophie (DIPES)', levels: _lToM2),
          Uy1Program(id: 'ENS-CO', name: 'Conseillers d’Orientation (DIPCO)', levels: _masterOnly),
        ],
      ),
      Uy1Faculty(
        id: 'iut-bois',
        name: 'IUT du Bois de Mbalmayo',
        programs: [
          Uy1Program(id: 'GCB', name: 'Génie Civil et Construction Bois', levels: _licenceOnly),
          Uy1Program(id: 'TIB', name: 'Transformation Industrielle du Bois', levels: _licenceOnly),
          Uy1Program(id: 'EAB', name: 'Ébénisterie et Ameublement', levels: _licenceOnly),
          Uy1Program(id: 'GEF', name: 'Gestion Forestière et Environnement', levels: _licenceOnly),
        ],
      ),
    ],
  ),
];

Uy1University findUniversity(String id) =>
    campusUniversities.firstWhere((u) => u.id == id, orElse: () => campusUniversities.first);

Uy1Faculty findFaculty(String univId, String facId) {
  final u = findUniversity(univId);
  return u.faculties.firstWhere((f) => f.id == facId, orElse: () => u.faculties.first);
}

Uy1Program findProgram(String univId, String facId, String progId) {
  final f = findFaculty(univId, facId);
  return f.programs.firstWhere((p) => p.id == progId, orElse: () => f.programs.first);
}
