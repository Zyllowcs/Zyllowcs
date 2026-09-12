# Nuance Protect

Anti-cheat **serveur-autoritaire** pour votre instance FiveM Nuance.

Aucun anti-cheat ne « contre tout ». Les menus et injecteurs évoluent. Ce qui tient vraiment, c’est :

1. **Le serveur décide** (argent, items, armes, véhicules, jobs).
2. **La ressource refuse de tourner ailleurs** (empreinte liée à `sv_licenseKey` + secret).
3. **Les events sensibles de Nuance sont protégés** (`SecureNetEvent` / `Config.ProtectedEvents`).
4. **Les abus OneSync sont coupés à la source** (explosions, entités, armes, particules).

## Ce que ça bloque

| Couche | Exemples |
| --- | --- |
| Connexion | Ban multi-identifiants + tokens HWID FiveM |
| Events | Events ESX/QB/menus, events Nuance listés, quotas |
| Combat | Give/remove weapon client, armes blacklist, godmode, vie/armure |
| Monde | Spawn véhicules/PED/objets, modèles admin (hydra, rhino…) |
| Dégâts | Explosions invisibles / orbital / spam, particules, projectiles |
| Mouvement | Speedhack et téléport (ignore spawn, routing buckets, avions) |
| Intégrité | Heartbeat, arrêt de ressource, watchdog `nuance-protect-wd` |

Le client ne sert qu’à signaler. **Un signal client ne ban jamais seul.**

## Liaison exclusive à votre serveur

1. Changez `Config.License.secret`.
2. Ajoutez votre `sv_licenseKey` dans `allowedServerLicenseKeys`.
3. `ensure nuance-protect`, lisez l’empreinte en console.
4. Collez-la dans `Config.License.expectedFingerprint`.
5. Relancez. Une copie fuitée s’arrête sur un autre serveur.

Pour durcir encore : chiffrer `server/*.lua` via **Cfx Asset Escrow** (le `fxmanifest` ignore déjà `config.lua`).

## Intégration Nuance

Le dépôt `Nuance-Studios/nuance` n’était pas accessible ici. L’AC est agnostique et expose :

```lua
exports['nuance-protect']:SecureNetEvent('nuance:giveItem', function(src, item, count)
    -- logique métier Nuance
end, { maxPerMinute = 8 })

exports['nuance-protect']:SecureNetEvent('nuance:giveMoney', function() end, { serverOnly = true })

exports['nuance-protect']:MarkSpawned(src)
exports['nuance-protect']:FlagPlayer(src, 'economy', 'giveMoney client', 'ban')
```

Ajoutez aussi vos events sensibles dans `Config.ProtectedEvents`.

## Commandes staff

ACE requis : `zyllow.ac.admin`. Bypass détections : `zyllow.ac.bypass`.

| Commande | Usage |
| --- | --- |
| `/acban [id] [raison]` | Ban + kick |
| `/acunban [license:...]` | Lève un ban |
| `/acwhitelist [id]` | Toggle bypass session |
| `/acinfo [id]` | Identifiants + strikes |
| `acbind` (console) | Recalcule l’empreinte |

## Installation

Voir [INSTALL.md](INSTALL.md).
