# CredHub

**Gestionnaire sécurisé de credentials — 100 % local, chiffré, mobile & web.**

CredHub (projet Flutter `moovmoney_refonte`) est une application de coffre-fort numérique pour stocker vos identifiants (projets, e-mails, mots de passe, URLs, notes, plateformes) directement sur votre appareil. Aucun compte cloud, aucun serveur : vos données restent chez vous.

[![Flutter](https://img.shields.io/badge/Flutter-3.10+-02569B?logo=flutter)](https://flutter.dev)
[![Plateformes](https://img.shields.io/badge/Plateformes-Android%20%7C%20iOS%20%7C%20Web%20%7C%20Desktop-6366F1)](https://github.com/Donchaminade/CredHub)
[![Licence](https://img.shields.io/badge/Licence-Privé-grey)]()

---

## Table des matières

- [Fonctionnalités](#fonctionnalités)
- [Captures & parcours](#captures--parcours)
- [Sécurité](#sécurité)
- [Récupération d'accès](#récupération-daccès)
- [Stack technique](#stack-technique)
- [Prérequis](#prérequis)
- [Installation](#installation)
- [Lancement](#lancement)
- [Structure du projet](#structure-du-projet)
- [Export & sauvegarde](#export--sauvegarde)
- [Icône de l'application](#icône-de-lapplication)
- [Android — verrouillage du téléphone](#android--verrouillage-du-téléphone)
- [Tests](#tests)
- [Dépôt Git](#dépôt-git)
- [Avertissements](#avertissements)
- [Feuille de route](#feuille-de-route)

---

## Fonctionnalités

### Coffre-fort & identifiants

- Création, édition, suppression et consultation d'identifiants
- Champs : **projet**, **e-mail**, **mot de passe**, **URL**, **nom d'utilisateur**, **dossier de stockage**, **notes**, **plateforme** (Mobile / Web / Desktop / Autre)
- Statistiques sur l'écran d'accueil (nombre total, répartition)
- Navigation par onglets : **Accueil**, **Identifiants**, **Paramètres**

### Verrouillage & authentification

- **Code PIN CredHub** à 6 chiffres (usage quotidien)
- **Verrouillage du téléphone** optionnel : schéma, PIN système, empreinte ou Face ID (via `local_auth`, pas biométrie seule)
- Verrouillage automatique au retour depuis l'arrière-plan (`soft lock`)
- Écran de démarrage animé (splash) avec effets « sécurité »

### Chiffrement local

- Stockage **Hive** + chiffrement **AES**
- Clé maître générée localement, enveloppée par le PIN et la phrase de récupération
- Migration automatique depuis d'anciennes versions (legacy)

### Récupération sans perte de données

Trois niveaux, du plus courant au dernier recours :

| Niveau | Quand l'utiliser | Effet |
|--------|------------------|--------|
| **Phrase de récupération** | Code PIN oublié | Nouveau PIN, données intactes |
| **2e facteur — défi mathématique** | PIN **et** phrase oubliés | Somme de 2 nombres secrets → réinitialisation complète |
| **Verrouillage téléphone** | Session déjà ouverte | Déverrouillage rapide (après 1er PIN de la session) |

Le 2e facteur est **gratuit, hors ligne** : deux nombres (1–9999) choisis à la création ; seule la **somme** dérive la clé (les nombres bruts ne sont jamais stockés). Indice personnel optionnel.

### Export & rappels

- Export en **PDF**, **Excel**, **CSV**, **JSON** (partage via `share_plus`)
- Rappel configurable dans les paramètres (seuils : 10, 20, 30, 40, 50 identifiants)
- Fichiers exportés **non chiffrés** — avertissement affiché à l'utilisateur

### Interface

- Thème sombre Material 3 (indigo / violet / cyan)
- Animations (`flutter_animate`), logo SVG CredHub
- Interface en **français**

---

## Captures & parcours

| Étape | Description |
|-------|-------------|
| Splash | Logo animé, grille et vagues « sécurité » |
| Configuration | PIN → confirmation → phrase de récupération → 2e facteur (nombres + indice) |
| Déverrouillage | Clavier PIN + option verrouillage téléphone |
| Coffre | Liste, détail, formulaire d'ajout/modification |

---

## Sécurité

```
┌─────────────────────────────────────────────────────────┐
│  Interface CredHub (Flutter)                            │
├─────────────────────────────────────────────────────────┤
│  VaultService                                           │
│    • Clé maître (mémoire session)                       │
│    • Enveloppes : PIN | phrase | somme urgence          │
├─────────────────────────────────────────────────────────┤
│  CryptoService (AES, dérivation, sel)                   │
├─────────────────────────────────────────────────────────┤
│  LocalStorageService (Hive chiffré)                     │
│  flutter_secure_storage (préférences sensibles)         │
└─────────────────────────────────────────────────────────┘
```

- **Aucune transmission réseau** des mots de passe pour le coffre
- Session en mémoire effacée au verrouillage
- Le 2e facteur mathématique est un **filet de secours**, pas un remplacement d'une phrase forte
- Les exports sont en clair : à stocker dans un endroit sûr ou à chiffrer vous-même

---

## Récupération d'accès

### 1. Phrase de récupération

Écran de verrouillage → **« Code oublié ? Récupérer avec la phrase secrète »** → saisie de la phrase → nouveau PIN à 6 chiffres.

### 2. Défi mathématique (2e facteur)

Si le 2e facteur a été configuré :

- **« PIN et phrase oubliés ? Défi mathématique »**
- Entrer la **somme** des deux nombres secrets
- Définir nouveau PIN, nouvelle phrase et nouveaux nombres

Configuration ou mise à jour : **Paramètres → Récupération d'urgence**.

### 3. Comptes existants (migration)

Les coffres créés avant l'ajout du 2e facteur peuvent le configurer depuis les paramètres sans perdre les données.

---

## Stack technique

| Composant | Package / technologie |
|-----------|------------------------|
| Framework | Flutter 3.10+ (Dart 3.10+) |
| État | `provider` |
| Stockage | `hive_flutter`, `flutter_secure_storage` |
| Chiffrement | `encrypt`, `crypto` |
| Auth appareil | `local_auth` |
| UI | Material 3, `google_fonts`, `flutter_animate`, `flutter_svg` |
| Export | `pdf`, `excel`, `share_plus`, `path_provider` |

---

## Prérequis

- [Flutter SDK](https://docs.flutter.dev/get-started/install) ≥ 3.10
- Android Studio / Xcode (selon la cible)
- Un appareil ou émulateur avec **verrouillage d'écran** configuré (recommandé pour le déverrouillage téléphone sur Android)

Vérifier l'environnement :

```bash
flutter doctor
```

---

## Installation

```bash
git clone https://github.com/Donchaminade/CredHub.git
cd CredHub
flutter pub get
```

> Le dossier local peut s'appeler `moovmoney_refonte` ; le nom du produit affiché est **CredHub**.

---

## Lancement

```bash
# Liste des appareils
flutter devices

# Android (rebuild complet après changement MainActivity / icônes)
flutter run

# Release Android
flutter build apk --release
```

**Hot restart** (`R`) après modification du `MainActivity` ou des icônes launcher.

---

## Structure du projet

```
lib/
├── main.dart                 # Point d'entrée, routage splash / lock / app
├── core/theme/               # AppTheme (couleurs, carte verre)
├── models/                   # Credential, PlatformType
├── providers/                # AppState (état global)
├── screens/
│   ├── splash_screen.dart
│   ├── lock_screen.dart      # PIN, setup, PinPad
│   ├── main_shell.dart       # Bottom navigation
│   ├── home_tab.dart
│   ├── credentials_tab.dart
│   ├── credential_form_screen.dart
│   ├── credential_detail_screen.dart
│   ├── settings_tab.dart
│   ├── recovery_screen.dart
│   ├── recovery_setup_screen.dart
│   └── emergency_recovery_screen.dart
├── services/
│   ├── vault_service.dart    # Coffre chiffré
│   ├── crypto_service.dart
│   ├── auth_service.dart     # local_auth
│   ├── export_service.dart
│   ├── preferences_service.dart
│   ├── local_storage_service.dart
│   └── migration_service.dart
└── widgets/
    ├── splash/               # Peintures animées
    └── export/               # Feuille d'export, rappels

assets/logo/                  # credhub_icon, logo SVG, icônes launcher
android/                      # FlutterFragmentActivity (local_auth)
ios/ | web/ | windows/ | linux/ | macos/
```

---

## Export & sauvegarde

Depuis **Paramètres → Sauvegarde & export** :

| Format | Extension | Usage typique |
|--------|-----------|---------------|
| PDF | `.pdf` | Lecture, impression |
| Excel | `.xlsx` | Tableur |
| CSV | `.csv` | Import outils tiers |
| JSON | `.json` | Sauvegarde structurée |

Les exports contiennent les mots de passe en clair. Ne les partagez pas par messagerie non sécurisée.

---

## Icône de l'application

L'icône launcher reprend le visuel du splash (`credhub_icon`). Régénération :

```bash
dart run flutter_launcher_icons
flutter clean
flutter run
```

Sur Android, si l'ancienne icône persiste : désinstaller l'app puis réinstaller.

---

## Android — verrouillage du téléphone

- `MainActivity` hérite de **`FlutterFragmentActivity`** (requis par `local_auth`)
- `biometricOnly: false` — schéma / PIN / empreinte système acceptés
- Si aucun verrouillage n'est configuré sur l'appareil, seul le **code CredHub** est disponible (message explicite dans l'UI)

---

## Tests

```bash
flutter test
flutter analyze
```

---

## Dépôt Git

```bash
git remote add origin https://github.com/Donchaminade/CredHub.git
git push -u origin main
```

**Dépôt :** [github.com/Donchaminade/CredHub](https://github.com/Donchaminade/CredHub)

---

## Avertissements

- CredHub **ne remplace pas** un gestionnaire de mots de passe professionnel audité (1Password, Bitwarden, etc.) pour des usages critiques en entreprise.
- **Perdre** le PIN, la phrase **et** la somme du 2e facteur = **perte définitive** des données.
- Sauvegardez la phrase et la somme (ou l'indice) dans un endroit sûr, séparé de l'appareil.
- Les fichiers exportés ne sont pas chiffrés.

---

## Feuille de route

- [ ] Synchronisation cloud optionnelle (chiffrée de bout en bout)
- [ ] Import depuis CSV / JSON
- [ ] Générateur de mots de passe
- [ ] Autofill système (Android/iOS)
- [ ] Mode clair
- [ ] Tests d'intégration coffre & récupération

---

## Auteur

**Donchaminade** — [CredHub sur GitHub](https://github.com/Donchaminade/CredHub)

---

<p align="center">
  <sub>CredHub v1.0.0 — Coffre-fort local · Vos clés, votre appareil.</sub>
</p>
