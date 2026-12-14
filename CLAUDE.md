# TransPorto — contexte pour Claude

Application de covoiturage au Togo (passagers, conducteurs, admin). Réponds en français.

## État du projet (au 2026-12-14)

- **Refonte complète décidée le 2026-12-10.** Le code actuel de `lib/` est l'ancienne version : des écrans Flutter avec des données fictives, sans backend branché. Il sera remplacé. Une copie est gardée dans la branche `archive/v1-ancienne-version`.
- **Les maquettes de la nouvelle version sont terminées et validées.** Le code n'est pas commencé.
- **Prochaine étape : le backend Laravel**, puis l'appli Flutter branchée dessus. Structure proposée : `backend/` pour Laravel et `app/` pour Flutter, dans ce dépôt. Fais-la valider avant de déplacer ou supprimer l'ancien code.

## Stack choisie

- **Appli mobile** : Flutter (Android d'abord).
- **Backend** : Laravel, API REST, PHP 8.3 ou plus, MySQL (ou SQLite en local).
- **Admin** : 9 écrans au format ordinateur. La techno n'est pas encore choisie (Flutter web ou pages Laravel) : demande avant de coder.
- **Fonctionnalités** : les mêmes que l'ancienne version (passager, conducteur, admin, vérification des documents, paiement Mobile Money). Le parcours de réservation est décrit dans `diagramme_reservation.md`.

## Maquettes : la référence pour toute l'interface

Canevas claude.ai : https://claude.ai/artifact/H1bz3HxoURyp9uwrqcuZZS (il ne s'ouvre qu'avec le compte claude.ai de l'utilisatrice). Il contient 44 écrans répartis en pages : Identité, Compte, Vérifications conducteur, Passager, Conducteur, Admin. Avant de coder un écran, lis l'artboard correspondant et reproduis-le.

**Identité « Couleurs du Togo » :**
- vert `#007A3D` : couleur principale, en-têtes, badge « Vérifié » ;
- jaune `#FFCE00` : boutons d'action et prix, toujours avec un texte foncé dessus ;
- rouge `#D21034` : petites touches seulement (point d'arrivée, alertes) ;
- nuit `#0B1A12` : texte ;
- menthe `#EEF6F1` : fonds des champs et des surfaces ;
- blanc : fond des écrans ;
- polices : Bricolage Grotesque pour les titres, Inter pour le texte.

**Préférences de l'utilisatrice (confirmées) :**
- Très peu de texte à l'écran : titres courts, pas de phrases d'explication, des icônes plutôt que des libellés.
- Des couleurs vives. Une première version en tons terre a été jugée terne. Une variante avec du bleu à la place du rouge a été rejetée : le rouge reste.
- Pas de grands vides : on les remplit avec des illustrations simples aux couleurs du drapeau.

## Règles métier décidées

- **Connexion** par téléphone (+228) et mot de passe, pour tous les rôles, admin compris.
- **Code OTP par SMS uniquement à l'inscription**, pour confirmer le numéro, jamais à chaque connexion. Le mot de passe oublié passe aussi par un code SMS.
- **Conducteur** : il doit faire valider sa pièce d'identité (recto, verso, selfie), son permis et son véhicule avant de pouvoir publier un trajet. C'est l'admin qui approuve ou rejette.
- **Paiement** Mobile Money avec **Mixx by Yas** (ex T-Money) et **Moov Money**. Chaque réservation payée donne un code au format `TP-XXXXX`, que le conducteur vérifie au départ.
- **Pas encore choisis** : le fournisseur SMS et l'agrégateur de paiement. En local, simule l'OTP et les paiements. Les clés d'API iront dans `.env`, jamais dans le code.
- Les chiffres des maquettes (commission de 10 %, prix, statistiques) sont des exemples, pas des règles.

## Environnement

- Versions de référence : Flutter 3.50.2 (Dart 3.14.2), PHP 8.4, Composer 2.x, JDK 17 ou 21.
- `flutter doctor --android-licenses` : c'est à l'utilisatrice de l'accepter elle-même.
- Sur un PC Windows avec XAMPP, le `php` de XAMPP (7.4) peut passer avant le bon dans le PATH. Vérifie `php -v` avant tout travail Laravel.

## Façon de travailler

- L'utilisatrice valide le visuel avant le code. Montre une étape, puis attends son retour avant la suivante.
- Fais un commit ou un push seulement quand elle le demande.
