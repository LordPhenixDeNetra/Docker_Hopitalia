Commandes pour lancer chaque compose :

**Pikine**

```powershell
cd "n:\OneDrive - Université Cheikh Anta DIOP de DAKAR\Docker_Images_Composes\Docker_Hopitalia\Hopitalia_Pikine"
docker compose up -d
```

**Richard-Toll**

```powershell
cd "n:\OneDrive - Université Cheikh Anta DIOP de DAKAR\Docker_Images_Composes\Docker_Hopitalia\Hopitalia_Richardtoll"
docker compose up -d
```

Pour arrêter : `docker compose down` (ajoute `-v` pour supprimer aussi les volumes de données).

Rappel : les deux utilisent les mêmes ports (`5433`, `5050`, `8080`, `80`), donc lance-les **un à la fois** sur la même machine.


<!-- docker exec -e PGPASSWORD=pikine123 -i hopitalia-pikine-postgres psql -v ON_ERROR_STOP=1 -U pikine -d pikine_db < init-admin.sql -->


<!-- docker exec -e PGPASSWORD=pikine123 -i hopitalia-pikine-postgres psql -v ON_ERROR_STOP=1 -U pikine -d pikine_db < seed-referentiels.sql -->