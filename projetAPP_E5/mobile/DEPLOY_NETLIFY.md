# Déployer BB-Rank sur Netlify

## 1. Prérequis

- Compte [Netlify](https://www.netlify.com/)
- Projet Supabase **actif** (non en pause)
- Repo Git (GitHub/GitLab) recommandé pour déploiement auto

## 2. Variables d'environnement Netlify

Dans **Site settings → Environment variables** :

| Variable | Valeur |
|----------|--------|
| `SUPABASE_URL` | `https://sywqaaibimmmjzttonso.supabase.co` |
| `SUPABASE_ANON_KEY` | Ta clé **anon public** (JWT `eyJ...`) |
| `SITE_URL` | *(optionnel)* Netlify remplit souvent `URL` au build ; tu peux forcer `https://ton-site.netlify.app` |

## 3. Créer le site Netlify

1. **Add new site** → **Import from Git**
2. Choisir le repo `projetAPP_E5`
3. **Base directory** : `mobile`
4. **Build command** : (déjà dans `netlify.toml`) `bash scripts/netlify_build.sh`
5. **Publish directory** : `build/web`
6. Ajouter les variables ci-dessus
7. **Deploy**

La première build peut prendre **10–15 min** (installation Flutter).

## 4. Configurer Supabase (obligatoire pour reset MDP)

Dans [Supabase Dashboard](https://supabase.com/dashboard) → ton projet → **Authentication** → **URL Configuration** :

- **Site URL** : `https://TON-SITE.netlify.app`
- **Redirect URLs** (ajouter toutes ces lignes) :
  ```
  https://TON-SITE.netlify.app/**
  https://TON-SITE.netlify.app/reset-password
  http://localhost:*/**
  ```

Sans ça, le lien « mot de passe oublié » dans l’email sera refusé.

## 5. Déploiement manuel (drag & drop — recommande si le build Git echoue)

1. Build **sur ton PC** (pas sur Netlify) :

```powershell
cd mobile
.\scripts\build_web.ps1 `
  -SupabaseUrl "https://sywqaaibimmmjzttonso.supabase.co" `
  -SupabaseAnonKey "eyJ..." `
  -SiteUrl "https://ton-site.netlify.app"
```

2. Ouvre [https://app.netlify.com/drop](https://app.netlify.com/drop)

3. Glisse **uniquement** le dossier `mobile\build\web` (avec `index.html` dedans).

**Important :** ne glisse pas le dossier `mobile` entier (sinon Netlify lit `netlify.toml` et relance un build qui echoue).

Alternative CLI :

```powershell
npx netlify-cli deploy --prod --dir=build\web
```

## 6. Vérifications après mise en ligne

- [ ] Connexion / inscription
- [ ] Mot de passe oublié → mail → lien → page **Nouveau mot de passe**
- [ ] Terrains / équipes / profil

## 7. Nom de domaine

Netlify fournit une URL du type `https://random-name.netlify.app`. Tu peux la renommer dans **Domain settings** et mettre à jour les URLs Supabase en conséquence.
