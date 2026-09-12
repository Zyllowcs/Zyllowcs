# Installation

## 1. Copier les ressources

Placez les dossiers dans `resources` :

```
resources/[nuance]/nuance-protect
resources/[nuance]/nuance-protect-wd
```

## 2. server.cfg

```cfg
# Après nuance et oxmysql (si vous l'utilisez)
ensure nuance
ensure nuance-protect
ensure nuance-protect-wd

add_ace group.admin zyllow.ac.admin allow
add_ace group.admin zyllow.ac.bypass allow
```

Les staff avec noclip / vanish (txAdmin, menu admin) **doivent** avoir `zyllow.ac.bypass` sinon ils seront flaggés.

## 3. Lier la ressource à CE serveur

1. Dans `config.lua`, remplacez `Config.License.secret` par une longue chaîne aléatoire.
2. Ajoutez votre clé Cfx :

```lua
allowedServerLicenseKeys = {
    'cfxk_votre_cle',
},
allowedProjectNames = {
    'Nuance',
},
```

3. Démarrez le serveur, copiez l’empreinte console dans `expectedFingerprint`.
4. Redémarrez `nuance-protect`.

## 4. Stockage des bans

- Par défaut : `data/bans.json` (via `SaveResourceFile`).
- Optionnel MySQL : importez `sql/schema.sql`, puis `Config.Storage.backend = 'oxmysql'`.

## 5. Logs Discord

Collez un webhook dans `Config.Logging.discordWebhook`.

Si `screenshot-basic` est started, une capture est demandée avant kick/ban.

## 6. Brancher Nuance

Dans vos scripts serveur Nuance, encapsulez **give item / money / job / revive / spawn véhicule** :

```lua
exports['nuance-protect']:SecureNetEvent('nuance:monEvent', handler, {
    serverOnly = true, -- recommandé pour tout event de récompense
})
```

Et à chaque spawn personnage :

```lua
exports['nuance-protect']:MarkSpawned(src)
```

Sans ça, un téléport de caractère peut être pris pour un cheat.

## 7. Réglages sensibles

- Trop de faux positifs voitures : augmentez `Config.Movement.inVehicle`.
- Trop de faux positifs avions : `inAir`.
- Explosions RP (braquages) : retirez des types dans `blockedTypes` ou désactivez temporairement via staff bypass.

Le heartbeat kick (pas ban) si le client ne répond plus — un crash n’est pas un cheat.
