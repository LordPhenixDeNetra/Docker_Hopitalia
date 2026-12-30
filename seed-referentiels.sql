-- ============================================================================
-- HOPITALIA BACKEND - DONNÉES DE RÉFÉRENCE (SEED)
-- ============================================================================
-- Source unique des listes de référence, à exécuter à la main sur une base dont
-- le schéma existe déjà (tables créées par Hibernate, ddl-auto: update).
-- Les valeurs viennent des anciens seeders Java (supprimés) et, pour la gestion du
-- personnel, des listes WinDev.
--
-- Contenu :
--   accueil urgence : circonstances, moyens de transport, références, structures
--   laboratoire     : bactériologie (antibiotiques, cultures, flores, KAOP,
--                     parasites), appareils et méthodes
--   personnel (RH)  : types de contrat, fonctions occupées, catégories socio-professionnelles
--
-- Non repris : actes, services, spécialités et exonérants (référentiel de facturation),
-- permissions et rôles (créés au démarrage du backend par RbacDataInitializer).
--
-- Rejouable : une valeur n'est ajoutée que si elle n'existe pas déjà
-- (comparaison sans tenir compte de la casse ni des espaces autour).
-- ============================================================================

BEGIN;

-- Circonstances d'accueil aux urgences
INSERT INTO circonstance_acceuil_urgence (nom_circonstance)
SELECT v.nom
FROM (VALUES
    ('Accident de la Circulation Routière'),
    ('Accident de la vie courante'),
    ('Accident de la Voie Publique'),
    ('Accident de sport'),
    ('Accident Domestique'),
    ('Accident du travail'),
    ('Accident ludique'),
    ('Accident scolaire ludique'),
    ('Affection médicochirurgicale'),
    ('Auto-mutilation par arme blanche'),
    ('Autres Type d’Accidents'),
    ('AVP par écrasement/manifestation'),
    ('Coups et blessures par agression'),
    ('Coups et blessures par rixe'),
    ('Pathologie Médicale'),
    ('Tentative d’autolyse')
) AS v(nom)
WHERE NOT EXISTS (
    SELECT 1 FROM circonstance_acceuil_urgence t WHERE lower(trim(t.nom_circonstance)) = lower(trim(v.nom))
);

-- Moyens de transport (accueil urgence)
INSERT INTO moyens_de_tansport_au (nom_moyens_trans)
SELECT v.nom
FROM (VALUES
    ('ambulance médicalisée'),
    ('Ambulance non médicalisée'),
    ('Avion'),
    ('Hélico'),
    ('lui/elle même'),
    ('Sapeurs pompiers'),
    ('taxi'),
    ('vehicule particulier')
) AS v(nom)
WHERE NOT EXISTS (
    SELECT 1 FROM moyens_de_tansport_au t WHERE lower(trim(t.nom_moyens_trans)) = lower(trim(v.nom))
);

-- Références (accueil urgence)
INSERT INTO reference_au (nom_reference_au)
SELECT v.nom
FROM (VALUES
    ('Centre de Santé'),
    ('CENTRE DE SANTE GRAND MBOUR'),
    ('CHR de LOUga'),
    ('Clinque privée'),
    ('Hopital Publique'),
    ('Lui/elle même'),
    ('Poste de Santé')
) AS v(nom)
WHERE NOT EXISTS (
    SELECT 1 FROM reference_au t WHERE lower(trim(t.nom_reference_au)) = lower(trim(v.nom))
);

-- Structures
INSERT INTO structure (struture)
SELECT v.nom
FROM (VALUES
    ('ABASS NDAO'),
    ('Centre de Santé Nabil Choucar'),
    ('centre de santé Yeumbeul'),
    ('CH DIALA JAM'),
    ('CHNFANN MALTE'),
    ('CHN PIKINE'),
    ('CHN TOUBA'),
    ('CHU DANTEC'),
    ('CHU FANN'),
    ('Clinique Casahous'),
    ('Clinique Médickane'),
    ('Clinique Sœur Coeur'),
    ('Clinique SJMA Assistance'),
    ('CS DIAMNIADIO'),
    ('CS KEUR MASSAR'),
    ('CVCT CHNFANN'),
    ('Garde à vue /Pénitence'),
    ('HMO'),
    ('HOPITAL REGIONAL DE THIES'),
    ('Hôpital Régional de DIOURBEL'),
    ('HPD'),
    ('MAME ABDOU PA'),
    ('PHILIP M SENGHOR'),
    ('SAMU MUNICIPAL')
) AS v(nom)
WHERE NOT EXISTS (
    SELECT 1 FROM structure t WHERE lower(trim(t.struture)) = lower(trim(v.nom))
);

-- Bactériologie : antibiotiques
INSERT INTO bacterio_antibiotique (antibiotique)
SELECT v.nom
FROM (VALUES
    ('Amoxicilline et Acide clavulanique'),
    ('Ampicilline'),
    ('Ampicilline et Sulbactam'),
    ('Azithromycine'),
    ('Aztreonam'),
    ('Benzylpénicilline'),
    ('Céfalotine'),
    ('Cefazoline'),
    ('Cefépime'),
    ('Céfixime'),
    ('Céfotaxime'),
    ('Céfoxitine'),
    ('Cefsulodine'),
    ('Ceftazidime'),
    ('Ceftriaxone'),
    ('Cefuroxime'),
    ('Chloramphénicol'),
    ('Ciprofloxacine'),
    ('Clarythromycine'),
    ('Clindamycine'),
    ('Colistine'),
    ('Cotrimoxazole'),
    ('Dalfopristine + Quinopristine'),
    ('Doxycycline'),
    ('Ertapénème')
) AS v(nom)
WHERE NOT EXISTS (
    SELECT 1 FROM bacterio_antibiotique t WHERE lower(trim(t.antibiotique)) = lower(trim(v.nom))
);

-- Bactériologie : cultures bactériennes
INSERT INTO bacterio_culture_bacterienne (nom_culture)
SELECT v.nom
FROM (VALUES
    ('Acinetobacter baumanii'),
    ('Acinetobacter baumanii et Candida albicans'),
    ('Acinetobacter lwoffi'),
    ('Acinetobacter spp'),
    ('Acinetobacter spp et Escherichia coli'),
    ('Acinetobacter spp et Pseudomonas aeruginosa'),
    ('Bacille Non fermentaire et Staphylococcus aureus'),
    ('Bacilles a Gram negatif anaerobies'),
    ('Bacilles a Gram Positif anaerobies'),
    ('Bacilles non fermentaires'),
    ('Bacilles non fermentaires et Candida albicans'),
    ('Bacilles non fermentaires et Citrobacter freundii'),
    ('Bacilles non fermentaires et Escherichia coli'),
    ('Bacilles non fermentaires et Klebsiella pneumoniae'),
    ('Bacteries anaerobies'),
    ('Brucella spp'),
    ('Burkholderia cepacia'),
    ('Burkholderia cepacia et Klebsiella pneumoniae'),
    ('Candida albicans'),
    ('Candida albicans et Bacille Non fermentaire'),
    ('Candida albicans et Escherichia coli'),
    ('Candida spp'),
    ('Chryseobacterium indologenes'),
    ('Chryseomonas luteola'),
    ('Citrobacter braakii'),
    ('Citrobacter werkmanii'),
    ('Enterobacter sakazakii'),
    ('Enterobacter spp'),
    ('Enterobacter spp et Bacilles non fermentaires'),
    ('Enterobacter spp et Candida albicans'),
    ('Enterobacter spp et Citrobacter freundii'),
    ('Enterobacter spp et Escherichia coli'),
    ('Enterobacter spp et Providencia spp'),
    ('Enterococcus faecalis'),
    ('Enterococcus spp'),
    ('Escherichia coli'),
    ('Escherichia coli et Acinetobacter baumanii'),
    ('Escherichia coli et Bacilles non fermentaires'),
    ('Escherichia coli et Brucella spp'),
    ('Escherichia coli et Candida albicans'),
    ('Escherichia coli et Enterobacter cloacae'),
    ('Escherichia coli et Enterobacter spp'),
    ('Escherichia coli et Klebsiella oxytoca'),
    ('Escherichia coli et Klebsiella pneumoniae'),
    ('Escherichia coli et Morganella morganii'),
    ('Escherichia coli et Proteus mirabilis'),
    ('Escherichia coli et Proteus vulgaris'),
    ('Escherichia coli et Providencia rettgeri'),
    ('Escherichia coli et Pseudomonas aeruginosa'),
    ('Escherichia coli et Raoultella ornithinolytica')
) AS v(nom)
WHERE NOT EXISTS (
    SELECT 1 FROM bacterio_culture_bacterienne t WHERE lower(trim(t.nom_culture)) = lower(trim(v.nom))
);

-- Bactériologie : flores bactériennes
INSERT INTO bacterio_flore_bacterienne (flore_bacterienne)
SELECT v.nom
FROM (VALUES
    ('Absence'),
    ('Bacilles a Gram Negatif'),
    ('Bacilles a Gram Negatif et Bacilles a Gram Positif'),
    ('Bacilles a Gram Negatif et Cocci a Gram Positif'),
    ('Bacilles a Gram Positif'),
    ('Cocci a Gram Negatif'),
    ('Cocci a Gram Positif'),
    ('Cocci a Gram Positif en amas'),
    ('Cocci a Gram Positif en amas et en diplocoques'),
    ('Cocci a Gram Positif en chainettes'),
    ('Cocci a Gram Positif en diplocoques'),
    ('Cocci a Gram Positif et bacilles a Gram Negatif'),
    ('Coccobacilles a Gram negatif'),
    ('Cocobacilles a Gram Positif'),
    ('Contamination vaginale'),
    ('Diplocoques a Gram Negatif'),
    ('Diplocoques a Gram Positif'),
    ('Flore desequilibree'),
    ('Flore equilibree'),
    ('Flore inexistante'),
    ('Flore pauvre'),
    ('Gardnerella vaginalis'),
    ('Levures')
) AS v(nom)
WHERE NOT EXISTS (
    SELECT 1 FROM bacterio_flore_bacterienne t WHERE lower(trim(t.flore_bacterienne)) = lower(trim(v.nom))
);

-- Bactériologie : KAOP
INSERT INTO bacterio_kaop (nom_kaop)
SELECT v.nom
FROM (VALUES
    ('Recherche négative'),
    ('Kystes de Giardia intestinalis'),
    ('Kystes d''Entamoeba coli'),
    ('Œufs d''Ascaris lumbricoides'),
    ('Larves de Strongyloïdes stercolaris'),
    ('Kystes de Blastocystis hominis'),
    ('Œufs de Taenia')
) AS v(nom)
WHERE NOT EXISTS (
    SELECT 1 FROM bacterio_kaop t WHERE lower(trim(t.nom_kaop)) = lower(trim(v.nom))
);

-- Bactériologie : parasites
INSERT INTO bacterio_parasites (nom_parasites)
SELECT v.nom
FROM (VALUES
    ('Recherche negative'),
    ('Kystes d''Entamoeba coli'),
    ('Oeufs d''Ascaris lumbricoides'),
    ('kystes d''Entamoeba histolytica'),
    ('Kystes de Blastocystis hominis')
) AS v(nom)
WHERE NOT EXISTS (
    SELECT 1 FROM bacterio_parasites t WHERE lower(trim(t.nom_parasites)) = lower(trim(v.nom))
);

-- Appareils et méthodes du laboratoire : rattachés, comme dans les seeders Java, à la première
-- spécialité dont le code fait au plus 5 caractères (colonne code_specialite limitée à 5).
-- Remplacer la sous-requête par le code voulu (ex. 'LAB') pour choisir la spécialité.
-- Un nom déjà présent n'est pas recréé, quelle que soit sa spécialité (évite les doublons
-- avec les lignes créées sans spécialité).

-- Laboratoire : appareils
INSERT INTO labo_appareil (nom_appareil, date_creation, code_specialite)
SELECT v.nom, CURRENT_DATE, s.code
FROM (VALUES
    ('SYSMEX'),
    ('COBAS'),
    ('ARCHITECT'),
    ('HUMASTAR'),
    ('MINI VIDAS')
) AS v(nom)
LEFT JOIN LATERAL (
    SELECT trim(code_specialite) AS code
    FROM specialite
    WHERE code_specialite IS NOT NULL AND length(trim(code_specialite)) BETWEEN 1 AND 5
    ORDER BY id
    LIMIT 1
) s ON TRUE
WHERE NOT EXISTS (
    SELECT 1 FROM labo_appareil t
    WHERE lower(trim(t.nom_appareil)) = lower(trim(v.nom))
);

-- Laboratoire : méthodes
INSERT INTO labo_methode (methode, date_creation, code_specialite)
SELECT v.nom, CURRENT_DATE, s.code
FROM (VALUES
    ('ELISA'),
    ('PCR'),
    ('IMMUNOCHROMATOGRAPHIE'),
    ('SPECTROPHOTOMETRIE'),
    ('MICROSCOPIE')
) AS v(nom)
LEFT JOIN LATERAL (
    SELECT trim(code_specialite) AS code
    FROM specialite
    WHERE code_specialite IS NOT NULL AND length(trim(code_specialite)) BETWEEN 1 AND 5
    ORDER BY id
    LIMIT 1
) s ON TRUE
WHERE NOT EXISTS (
    SELECT 1 FROM labo_methode t
    WHERE lower(trim(t.methode)) = lower(trim(v.nom))
);

-- Gestion du personnel : types de contrat (STATUT), fonctions occupées (FONCTION),
-- catégories socio-professionnelles (POSTE) et types de départ (TYPE_DEPART), repris de WinDev.
-- La contrainte CHECK des anciennes installations (3 types seulement) est d'abord retirée
-- (voir db/migration/V20261128_01__rh_referentiel_nouveaux_types.sql).
-- Ne fait rien si la table rh_referentiel n'existe pas encore (module RH pas encore déployé).
DO $$
BEGIN
    IF to_regclass('rh_referentiel') IS NOT NULL THEN
        ALTER TABLE rh_referentiel DROP CONSTRAINT IF EXISTS rh_referentiel_type_check;
        INSERT INTO rh_referentiel (type, libelle, actif)
        SELECT v.type, v.libelle, TRUE
        FROM (VALUES
            ('STATUT', 'CDI'),
            ('STATUT', 'COLLECTIVITE LOCALE'),
            ('STATUT', 'CONTRACTUEL MSAS'),
            ('STATUT', 'CONTROLEUR'),
            ('STATUT', 'ETAT'),
            ('STATUT', 'PRESTATAIRE'),
            ('STATUT', 'SOUKHEU'),
            ('STATUT', 'STAGIAIRE'),
            ('STATUT', 'VACATAIRE'),
            ('FONCTION', 'CHEF DE SERVICE SOCIAL'),
            ('FONCTION', 'CHEF DE SERVICE URGENCES'),
            ('FONCTION', 'CHEF DE SERVICE UROLOGIE'),
            ('FONCTION', 'CHEF DIVISION COMPTA MATIERE'),
            ('FONCTION', 'CHEF DIVISION ECONOMAT'),
            ('FONCTION', 'CHEF DIVISION FINANCE'),
            ('FONCTION', 'CHEF DIVISION INFORMATIQUE'),
            ('FONCTION', 'CHEF DIVISION RH'),
            ('FONCTION', 'CHEF D''UNITE ACCUEIL'),
            ('FONCTION', 'CHEF D''UNITE BAF'),
            ('FONCTION', 'CHEF D''UNITE BUREAU DES ENTREES'),
            ('FONCTION', 'CHEF D''UNITE BUREAU DES USAGERS'),
            ('FONCTION', 'CHEF D''UNITE CAISSE PRINCIPALE'),
            ('FONCTION', 'CHEF D''UNITE CAISSIERE PRINCIPALE'),
            ('FONCTION', 'CHEF D''UNITE CPN'),
            ('FONCTION', 'CHEF D''UNITE POSTE OP'),
            ('FONCTION', 'CHEF D''UNITE SECRETARIAT'),
            ('FONCTION', 'CHIRURGIEN'),
            ('FONCTION', 'CHIRURGIEN DENTISTE'),
            ('FONCTION', 'CHIRURGIEN PEDIATRE'),
            ('FONCTION', 'COMMIS D''ADMINISTRATION'),
            ('FONCTION', 'COMPTABLE'),
            ('FONCTION', 'COMPTABLE MATIERE SECONDAIRE'),
            ('FONCTION', 'CONSEILLER SPECIAL DU DIRECTEUR'),
            ('POSTE', 'INSTRUMENTISTE'),
            ('POSTE', 'JARDINIER'),
            ('POSTE', 'JURISTE'),
            ('POSTE', 'LAVEUR'),
            ('POSTE', 'LINGERE'),
            ('POSTE', 'MAÇON'),
            ('POSTE', 'MANIPULATEUR RADIO'),
            ('POSTE', 'MANOEUVRE'),
            ('POSTE', 'MEDECIN'),
            ('POSTE', 'MEDECIN CARDIOLOGUE'),
            ('POSTE', 'MEDECIN DE GARDE'),
            ('POSTE', 'MEDECIN DERMATOLOGUE'),
            ('POSTE', 'MEDECIN DIABETOLOGUE'),
            ('POSTE', 'MEDECIN GYNECOLOGUE'),
            ('POSTE', 'MEDECIN NEUROLOGUE'),
            ('POSTE', 'MEDECIN OPHTALMOLOGUE'),
            ('POSTE', 'MEDECIN ORL'),
            ('POSTE', 'MEDECIN ORTHOPEDISTE'),
            ('POSTE', 'MEDECIN PEDIATRE'),
            ('POSTE', 'MEDECIN RADIOLOGUE'),
            ('POSTE', 'MEDECIN URGENTISTE'),
            ('POSTE', 'MEDECIN UROLOGUE'),
            ('POSTE', 'MEDIATRICE COMMUNAUTAIRE'),
            ('POSTE', 'NEONATOLOGIE'),
            ('POSTE', 'OPERATEUR DE SAISIE'),
            ('TYPE_DEPART', 'ABANDON'),
            ('TYPE_DEPART', 'AFFECTATION'),
            ('TYPE_DEPART', 'DECEDE'),
            ('TYPE_DEPART', 'DISPONIBILITE'),
            ('TYPE_DEPART', 'FIN DE CONTRAT'),
            ('TYPE_DEPART', 'RETRAITE'),
            ('TYPE_DEPART', 'RUPTURE DE CONTRAT')
        ) AS v(type, libelle)
        WHERE NOT EXISTS (
            SELECT 1 FROM rh_referentiel r
            WHERE r.type = v.type AND lower(trim(r.libelle)) = lower(trim(v.libelle))
        );
    END IF;
END $$;

COMMIT;
