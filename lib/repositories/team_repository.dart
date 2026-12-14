// `Databases.*Document` est marqué déprécié par le SDK Dart 26 au profit de
// `TablesDB.*Row` (Appwrite 1.8). Le schéma du projet est encore déclaré en
// collections/documents (`uniflow-we/scripts/appwrite-schema.mjs`) et la
// migration vers TablesDB se fera pour les trois clients en même temps ; on
// ignore la dépréciation ici, fichier par fichier, sans assouplir l'analyse
// globale.
// ignore_for_file: deprecated_member_use

import 'package:appwrite/appwrite.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/appwrite_service.dart';
import '../models/team_member.dart';
import '../providers/appwrite_provider.dart';

/// Accès à la collection `team_members`.
///
/// Lecture seule : l'ajout, la modification et la suppression d'un membre se
/// font **uniquement** depuis l'espace d'administration du web, qui passe par
/// la Function `team-roster` après vérification du rôle ADMIN côté serveur. La
/// collection n'accorde aucune écriture, sans quoi n'importe quel compte
/// connecté pourrait effacer la page publique de l'équipe.
class TeamRepository {
  final AppwriteService _service;

  TeamRepository(this._service);

  /// Membres de l'équipe, dans l'ordre voulu par l'administration.
  ///
  /// Le tri est demandé au serveur (`displayOrder`) plutôt que refait ici :
  /// c'est ce qui garantit que le mobile, le desktop et le web listent les
  /// mêmes personnes dans le même ordre.
  Future<List<TeamMember>> getMembers() async {
    try {
      final response = await _service.databases.listDocuments(
        databaseId: _service.databaseId,
        collectionId: 'team_members',
        queries: [Query.orderAsc('displayOrder'), Query.limit(100)],
      );
      if (response.documents.isNotEmpty) {
        return response.documents.map((doc) => TeamMember.fromDocument(doc)).toList();
      }
    } catch (_) {
      // BaaS non joignable ou collection non initialisée : repli sur les membres locaux.
    }
    return defaultTeamMembers;
  }
}

/// Équipe KERNEL FORGE officielle (12 membres, 4 pôles — alignée sur https://kernelforge.codes/team).
/// Assure une consultation fluide 100% hors-ligne.
final List<TeamMember> defaultTeamMembers = [
  TeamMember(
    id: 'ravel',
    slug: 'ravel',
    name: 'Nghomsi Feukouo Ravel',
    github: 'Archlord12345',
    email: 'ravelnghomsi@kernelforge.codes',
    team: 'Direction & CEO',
    subTeam: 'Direction & CEO',
    role: 'Fondateur & CEO · Architecte logiciel',
    badge: 'Direction & CEO',
    accent: 'cyan',
    avatarFileId: 'assets/team/ravel.jpg',
    displayOrder: 0,
    bio: 'Vision produit, architecture full-stack (web, mobile, desktop) & agents IA.',
    linkedin: 'https://www.linkedin.com/in/kernelforge',
    website: 'https://kernelforge.codes/team/ravel',
  ),
  TeamMember(
    id: 'aliya',
    slug: 'aliya',
    name: 'Aliyatou Rachid Oumou Tourab',
    github: 'aliya-nadi',
    email: 'oumou.aliyatou@facsciences-uy1.cm',
    team: 'Design, Produit & Marketing',
    subTeam: 'Design, Produit & Marketing',
    role: 'UI/UX Designer, Marketing & Full-Stack',
    badge: 'Design & Marketing',
    accent: 'purple',
    avatarFileId: 'assets/team/aliya.webp',
    displayOrder: 1,
    bio: 'Design UI/UX, graphisme, marketing & frontend Flutter.',
    linkedin: 'https://www.linkedin.com/in/oumou-tourab-aliyatou-rachid-a2b548358',
    website: 'https://kernelforge.codes/team/aliya',
  ),
  TeamMember(
    id: 'judith',
    slug: 'judith',
    name: 'Mandeng Judith Oceanne',
    github: 'oceannemj',
    email: 'judithoceanne12@gmail.com',
    team: 'Design, Produit & Marketing',
    subTeam: 'Design, Produit & Marketing',
    role: 'Design, Produit & Développeuse mobile',
    badge: 'Design & Mobile',
    accent: 'emerald',
    avatarFileId: 'assets/team/judith.jpg',
    displayOrder: 2,
    bio: 'Design produit, interfaces & applications mobiles.',
    website: 'https://kernelforge.codes/team/judith',
  ),
  TeamMember(
    id: 'william',
    slug: 'william',
    name: 'Meli William',
    github: 'WilliamMeli27',
    email: 'meliwilliam74@gmail.com',
    team: 'Développeurs & Produits',
    subTeam: 'Développeurs & Produits',
    role: 'Développeur mobile & backend',
    badge: 'Mobile & Backend',
    accent: 'amber',
    avatarFileId: 'assets/team/william.jpg',
    displayOrder: 3,
    bio: 'Applications React Native, Java & Dart.',
    website: 'https://kernelforge.codes/team/william',
  ),
  TeamMember(
    id: 'sandra',
    slug: 'sandra',
    name: 'Febnchak M. Borelle Sandra',
    github: 'FEBNCHAK',
    email: 'sandraborelle0@gmail.com',
    team: 'Développeurs & Produits',
    subTeam: 'Développeurs & Produits',
    role: 'Développeuse full-stack · Mobile & Web',
    badge: 'Mobile & Web',
    accent: 'emerald',
    avatarFileId: 'assets/team/sandra.jpg',
    displayOrder: 4,
    bio: 'Applications mobiles & web, de la maquette au déploiement.',
    website: 'https://kernelforge.codes/team/sandra',
  ),
  TeamMember(
    id: 'hassane',
    slug: 'hassane',
    name: 'Hassane Youssouf Oumar',
    github: 'Hawadja',
    email: 'h.hawadja1@gmail.com',
    team: 'Développeurs & Produits',
    subTeam: 'Développeurs & Produits',
    role: 'Développeur full-stack · Backend & Réseaux',
    badge: 'Backend & Réseaux',
    accent: 'rose',
    avatarFileId: 'assets/team/hassane.webp',
    displayOrder: 5,
    bio: 'APIs NestJS, bases de données, mobile & réseaux.',
    linkedin: 'https://www.linkedin.com/in/hawadja-yusuf-9a7565406',
    website: 'https://kernelforge.codes/team/hassane',
  ),
  TeamMember(
    id: 'aristide',
    slug: 'aristide',
    name: 'Emctheu Aristide Bienvenu',
    github: 'arispacco',
    email: '',
    team: 'Développeurs & Produits',
    subTeam: 'Développeurs & Produits',
    role: 'Développeur full-stack & mobile · IA & Cloud',
    badge: 'Mobile · IA & Cloud',
    accent: 'blue',
    avatarFileId: 'assets/team/aristide.webp',
    displayOrder: 6,
    bio: 'Android Kotlin/Compose, Flutter, Node.js & agents IA.',
    linkedin: 'https://www.linkedin.com/in/aristide-emctheu-077965390',
    website: 'https://kernelforge.codes/team/aristide',
  ),
  TeamMember(
    id: 'marcel',
    slug: 'marcel',
    name: 'Tessoh Marcel',
    github: 'TesMarcel',
    email: 'tesmarcel48@gmail.com',
    team: 'Développeurs & Produits',
    subTeam: 'Développeurs & Produits',
    role: 'Développeur web & produits',
    badge: 'Web & Produits',
    accent: 'blue',
    avatarFileId: 'assets/team/marcel.jpg',
    displayOrder: 7,
    bio: 'JavaScript/TypeScript, extensions Chrome & projets communautaires.',
    website: 'https://kernelforge.codes/team/marcel',
  ),
  TeamMember(
    id: 'juvenal',
    slug: 'juvenal',
    name: 'Sineng Kengni Juvenal',
    github: 'SKJUV',
    email: 'sinengjuvenal@gmail.com',
    team: 'Sécurité, Cloud & Infrastructure',
    subTeam: 'Sécurité, Cloud & Infrastructure',
    role: 'Architecte full-stack · Sécurité & IA',
    badge: 'Sécurité & IA',
    accent: 'indigo',
    avatarFileId: 'assets/team/juvenal.jpg',
    displayOrder: 8,
    bio: 'APIs sécurisées, Rust, agents IA (MCP) & cybersécurité.',
    website: 'https://kernelforge.codes/team/juvenal',
  ),
  TeamMember(
    id: 'ange',
    slug: 'ange',
    name: 'Mokam Ange Gabrielle',
    github: 'Ange55-star',
    email: 'gabriellemokam9@gmail.com',
    team: 'Sécurité, Cloud & Infrastructure',
    subTeam: 'Sécurité, Cloud & Infrastructure',
    role: 'Développeuse backend · DevSecOps',
    badge: 'Backend & DevSecOps',
    accent: 'cyan',
    avatarFileId: 'assets/team/ange.jpg',
    displayOrder: 9,
    bio: 'NestJS, Docker, CI/CD & cybersécurité défensive.',
    linkedin: 'https://www.linkedin.com/in/gabrielle-mokam-968389326',
    website: 'https://kernelforge.codes/team/ange',
  ),
  TeamMember(
    id: 'pierre',
    slug: 'pierre',
    name: 'Tchinda Fogang Pierre Legrand',
    github: '',
    email: '',
    team: 'Sécurité, Cloud & Infrastructure',
    subTeam: 'Sécurité, Cloud & Infrastructure',
    role: 'Développeur full-stack · Analyste Sécurité',
    badge: 'Full-Stack & OWASP',
    accent: 'amber',
    avatarFileId: 'assets/team/pierre.webp',
    displayOrder: 10,
    bio: 'React/TypeScript, Node.js/Django & sécurité applicative (OWASP).',
    linkedin: 'https://www.linkedin.com/in/tchinda-fogang-pierre-legrand-869330350',
    website: 'https://kernelforge.codes/team/pierre',
  ),
  TeamMember(
    id: 'charles',
    slug: 'charles',
    name: 'Charles Cyrille Kamga Mukam',
    github: '',
    email: '',
    team: 'Sécurité, Cloud & Infrastructure',
    subTeam: 'Sécurité, Cloud & Infrastructure',
    role: 'Développeur Backend & Systèmes · Cybersécurité',
    badge: 'Systèmes & AppSec',
    accent: 'rose',
    avatarFileId: 'assets/team/charles.webp',
    displayOrder: 11,
    bio: 'Python (FastAPI/Flask), Linux/Sockets C, WebRTC & AppSec.',
    linkedin: 'https://www.linkedin.com/in/charles-kamga-mukam',
    website: 'https://kernelforge.codes/team/charles',
  ),
];

final teamRepositoryProvider = Provider<TeamRepository>((ref) {
  return TeamRepository(ref.watch(appwriteServiceProvider));
});

/// L'équipe telle que l'affiche l'écran `/equipe`.
///
/// Aucune session n'est requise : la collection est lisible par tous, comme la
/// page publique du web.
final teamMembersProvider = FutureProvider<List<TeamMember>>((ref) async {
  return ref.read(teamRepositoryProvider).getMembers();
});
