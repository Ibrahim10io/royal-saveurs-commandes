# Royal Saveurs Labège — Espace restaurant

Admin séparé du site client : commandes, produits/prix/disponibilité, statistiques.

- Site client : https://ibrahim10io.github.io/royal-saveurs-labege/
- Admin prévu : https://ibrahim10io.github.io/royal-saveurs-commandes/
- Aperçu démo local : ouvrir `index.html?demo=1` — données fictives clairement affichées.

## État

Les fichiers sont prêts, mais l'admin n'est pas encore connecté : il faut un nouveau projet Supabase Royal Saveurs et le nouveau dépôt GitHub `royal-saveurs-commandes`. Aucun identifiant n'a été inventé.

## Mise en service exacte

### 1. Créer le projet Supabase
1. Aller sur https://supabase.com/dashboard et créer un projet nommé `royal-saveurs-labege`.
2. Choisir un mot de passe base de données fort et le garder dans un gestionnaire de mots de passe. Ne pas le coller dans le chat.
3. Attendre la fin de création du projet.

### 2. Créer les tables et la sécurité
1. Ouvrir `supabase-royal-saveurs.sql`.
2. Remplacer `REMPLACER_PAR_EMAIL_GERANT@exemple.fr` par l'email réel du gérant, et ajouter une ligne par membre autorisé si besoin.
3. Dans Supabase : **SQL Editor → New query**, coller tout le fichier, **Run**.
4. Vérifier : tables `staff_emails`, `produits`, `commandes` créées, RLS activée, 6 produits présents avec prix vides.

### 3. Sécuriser Auth
1. Supabase : **Authentication → Providers → Email**.
2. Désactiver **Allow new users to sign up**.
3. Garder le fournisseur Email activé.
4. **Authentication → URL Configuration** :
   - Site URL : `https://ibrahim10io.github.io/royal-saveurs-commandes/`
   - Redirect URL : `https://ibrahim10io.github.io/royal-saveurs-commandes/**`
5. **Authentication → Users → Invite user** : inviter uniquement l'email présent dans `staff_emails`. Le gérant crée lui-même son mot de passe depuis le lien reçu ; l'écran « Crée ton mot de passe » est déjà dans l'admin.

### 4. Brancher l'admin
1. Supabase : **Settings → API**.
2. Copier uniquement **Project URL** et la clé **publishable / anon**.
3. Dans `index.html`, remplir :
   ```js
   const CONFIG={SUPABASE_URL:"https://XXXX.supabase.co",SUPABASE_PUBLISHABLE_KEY:"..."};
   ```
4. Ne jamais mettre la clé `service_role`, une clé secrète ou le mot de passe base de données dans le code, GitHub ou le chat.

### 5. Publier dans un nouveau dépôt GitHub
1. Créer le dépôt public `Ibrahim10io/royal-saveurs-commandes` avec README.
2. Pousser `index.html`, `README.md`, `supabase-royal-saveurs.sql`, `INTEGRATION-CLIENT.md`.
3. GitHub : **Settings → Pages → Deploy from a branch → main → / (root)**.
4. Vérifier https://ibrahim10io.github.io/royal-saveurs-commandes/ en mobile et PC.

### 6. Brancher le site client
Suivre `INTEGRATION-CLIENT.md` : lecture `produits_publics`, création commande via `creer_commande`, suivi via `suivi_commande`, SMS gardé en secours. Ne brancher qu'après le test admin, avec les prix confirmés par le gérant.

### 7. Test complet obligatoire
1. Connexion admin avec l'email autorisé ; vérifier qu'un email non autorisé est refusé.
2. Lecture anonyme de `commandes` : doit retourner vide/refusé.
3. Changer un prix et une disponibilité dans l'admin, vérifier le site client.
4. Passer une commande test clairement libellée, la faire avancer Nouvelle → Acceptée → En préparation → Prête → Terminée, vérifier le suivi client.
5. Vérifier les statistiques du jour.

## Sécurité
- Inscriptions publiques fermées.
- Allowlist `staff_emails` appliquée par RLS et `is_staff()`.
- Seule la clé publishable va dans le navigateur.
- Les clients ne lisent jamais la table commandes ; ils passent par des fonctions limitées.
