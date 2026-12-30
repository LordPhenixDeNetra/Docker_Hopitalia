-- ============================================================
-- Referentiel CSPA : services, specialites, actes, exonerants
-- Source : src/main/resources/seed/cspa/ (exports WinDev Etat_Table_*.XLS)
--
-- Contenu : 29 services, 29 specialites, 391 actes, 4 types d'exonerants,
--           42 exonerants (1 ligne source sans nom ignoree : identifiant 13).
--
-- Script IDEMPOTENT et NON DESTRUCTIF :
--   * services, specialites, actes : upsert sur le code (code_service, code_specialite, ref_acte) ;
--     une relance remet ces lignes CSPA dans l'etat du fichier sans toucher aux autres lignes ;
--   * types d'exonerants et exonerants : insertion seulement s'ils n'existent pas deja ;
--   * aucune suppression, aucune modification des entrees/prestations/agents existants.
--
-- Prerequis : schema cree par Hibernate (ddl-auto: update) et migration
--   V20261125_01 (type_exonerant) appliquee ; script a jouer apres le premier demarrage.
--   Les blocs ci-dessous reprennent cette migration pour une base qui ne l'aurait pas encore
--   (table, index unique, colonne, FK et index exonerant) ; la reprise des donnees de l'ancienne
--   colonne exonerant.type reste du ressort de la migration.
--
-- Liens (comme dans l'application) :
--   specialite -> service    : nom du service (fichier) -> code_service -> service_id
--   acte       -> specialite : specialite deduite du libelle (le fichier ACTE n'a pas de colonne specialite)
--   exonerant  -> type       : TYPE_EXONERANT du fichier -> type_exonerant.libelle
--
-- Choix et corrections :
--   * service.afficher = TRUE, administration = FALSE ; laboratoire = TRUE pour LABORATOIRE (code 5).
--   * specialite 25456 : 'MATERNITÉE' (source) -> 'MATERNITE', service CMU (source).
--   * specialite 4567 COMPTABLE_PHARM : la source indiquait SERVICE IMAGERIE ; rattachee a
--     PHARMACIE CONFECTION KIT (code 3), comme COMPTABLE_PHARM dans le seed polyclinique. A revalider.
--   * specialite 1102 CHIRURGIE ORTHOPEDIE : la source indiquait CHIRURGIE ; rattachee au service
--     CHIRURGIE ORTHO (code 33) qui existe dans le fichier SERVICES. A revalider.
--   * specialite 'M A P A' sans code : code et libelle 'MAPA' (unique), service CARDIOLOGIE.
--   * actes : rattachement a la specialite deduit du libelle (consultations, examens, chirurgie, etc.),
--     recoupe avec le seed polyclinique pour les libelles identiques. A revoir dans l'application si besoin.
--     - noms normalises (espaces multiples reduits, espaces autour supprimes) ; references et prix repris tels quels ;
--     - reference '7O3' (HOSPITALISATION CAB INDU 06 JOURS) conservee : probablement '703', mais '703'
--       appartient deja a TICKET BLOC HYTERCTOMIE ;
--     - references a zero initial (0213, 01254, ...) conservees en texte ;
--     - aucun doublon de reference et aucun doublon de nom ;
--     - disponibilite = TRUE, plan_sesame = FALSE, personnel = FALSE (absents du fichier) ;
--     - services 11 SPECIALITE, 12 CONS PIED DIABETO, 37 SERVICE IMAGERIE et 85 PETIT CHIRUGIE
--       sans specialite rattachee (le fichier SPECIALITE ne leur associe aucune specialite) ;
--       les specialites 4567 COMPTABLE_PHARM et 25456 MATERNITE (CMU) n'ont aucun acte rattache.
--   * exonerants : identifiant source non repris (pas de colonne dediee).
--     - pourcentage lu dans le libelle (nom ou prenom, ex. 'CAS SOCIAL 50%', 'PAMECAS 70%', 'MSE 80%') ;
--     - 20 libelles sans pourcentage : PERSONNEL = 100 ; les 19 autres (14 IMP + 5 mutuelles) = 80
--       (defaut a confirmer) ;
--     - disponibilite = TRUE, solide/limite/seuil = 0, p_j = FALSE, afficher_matricule = FALSE ;
--     - 'M UTUELLE DE SANTE DE ENTREPRISE' (source) -> 'MUTUELLE DE SANTE DE ENTREPRISE' (prenom 'MSE 80%') ;
--     - espaces normalises dans les libelles et adresses ; les autres libelles source (y compris
--       'MUTELLE ...' et libelles tronques) sont conserves.
--   * NON importe : Etat_Table_MOTIF_EXONERATION (aucune table de reference ; prestation.motif_exoneration
--     est un texte libre), Etat_Table_CATEGORIE_EXON (fichier vide), liste des produits.xlsx
--     (noms seuls : ni code, ni prix, ni stock, ni type ; produit.code_produit est obligatoire et unique).
--
-- Points a valider (prix repris tels quels, non corriges) :
--   * prix 0 : HIV, CRACHAT, HOPITALISATION 3 JOURS SIMPLE (ref 3112) ;
--     alors que HOSPITALISATION 03 JOURS SIMPLE (ref 325567) vaut 9000 ;
--   * EXTRACTION DE TROIS DENTS ADULTE (ref 9355552) = 3000, contre 2 dents = 6000 et 4 dents = 12000 ;
--   * SOINS 6000 (ref 322333) = 8000 (le libelle annonce 6000) ;
--   * libelles avec fautes de frappe conserves (CONSLTATION, CONSUTATION, EXTTRACTION, BILURIBINE, ...).
-- ============================================================
BEGIN;

-- 0. Pre-requis schema (reprise de V20261125_01 et colonne laboratoire)
ALTER TABLE service ADD COLUMN IF NOT EXISTS laboratoire BOOLEAN;

CREATE TABLE IF NOT EXISTS type_exonerant (
    id      BIGSERIAL PRIMARY KEY,
    libelle VARCHAR(100) NOT NULL
);
CREATE UNIQUE INDEX IF NOT EXISTS ux_type_exonerant_libelle
    ON type_exonerant (lower(trim(libelle)));
ALTER TABLE exonerant ADD COLUMN IF NOT EXISTS type_exonerant_id BIGINT;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM information_schema.table_constraints tc
        JOIN information_schema.key_column_usage kcu
          ON kcu.constraint_name = tc.constraint_name
         AND kcu.table_name = tc.table_name
        WHERE tc.table_name = 'exonerant'
          AND tc.constraint_type = 'FOREIGN KEY'
          AND kcu.column_name = 'type_exonerant_id'
    ) THEN
        ALTER TABLE exonerant
            ADD CONSTRAINT fk_exonerant_type_exonerant
            FOREIGN KEY (type_exonerant_id) REFERENCES type_exonerant (id);
    END IF;
END $$;
CREATE INDEX IF NOT EXISTS idx_exonerant_type_exonerant ON exonerant (type_exonerant_id);

-- 1. Services (29)
INSERT INTO service (code_service, nom_service, afficher, administration, laboratoire) VALUES
    ('1', 'CMU', TRUE, FALSE, FALSE),
    ('8', 'RADIOLOGIE', TRUE, FALSE, FALSE),
    ('7', 'PEDIATRIE', TRUE, FALSE, FALSE),
    ('4', 'CABINET DENTAIRE', TRUE, FALSE, FALSE),
    ('5', 'LABORATOIRE', TRUE, FALSE, TRUE),
    ('6', 'SERVICE GENERAL', TRUE, FALSE, FALSE),
    ('9', 'DERMATOLOGIE', TRUE, FALSE, FALSE),
    ('56', 'CARDIOLOGIE', TRUE, FALSE, FALSE),
    ('54', 'GYNECOLOGIE', TRUE, FALSE, FALSE),
    ('10', 'UROLOGIE', TRUE, FALSE, FALSE),
    ('2', 'NEUROLOGIE', TRUE, FALSE, FALSE),
    ('76', 'MEDECINE', TRUE, FALSE, FALSE),
    ('75', 'ORL', TRUE, FALSE, FALSE),
    ('51', 'ECHOGRAPHIE', TRUE, FALSE, FALSE),
    ('98', 'MATERNITE', TRUE, FALSE, FALSE),
    ('3', 'PHARMACIE CONFECTION KIT', TRUE, FALSE, FALSE),
    ('55', 'GASTRO', TRUE, FALSE, FALSE),
    ('12', 'CONS PIED DIABETO', TRUE, FALSE, FALSE),
    ('85', 'PETIT CHIRUGIE', TRUE, FALSE, FALSE),
    ('25', 'URGENCE', TRUE, FALSE, FALSE),
    ('37', 'SERVICE IMAGERIE', TRUE, FALSE, FALSE),
    ('11', 'SPECIALITE', TRUE, FALSE, FALSE),
    ('13', 'CHIRURGIE', TRUE, FALSE, FALSE),
    ('14', 'RHUMATOLOGIE', TRUE, FALSE, FALSE),
    ('15', 'PNEUMOLOGIE', TRUE, FALSE, FALSE),
    ('17', 'NEPHROLOGIE', TRUE, FALSE, FALSE),
    ('19', 'DIABETOLOGIE', TRUE, FALSE, FALSE),
    ('33', 'CHIRURGIE ORTHO', TRUE, FALSE, FALSE),
    ('88', 'ENDOCRINOLOGIE', TRUE, FALSE, FALSE)
ON CONFLICT (code_service) DO UPDATE SET
    nom_service = EXCLUDED.nom_service,
    afficher = EXCLUDED.afficher,
    administration = EXCLUDED.administration,
    laboratoire = EXCLUDED.laboratoire;

-- 2. Specialites (29) : service_id, nom_service, code_service resolus depuis le service
--    Corrections par rapport au fichier SPECIALITE : 25456 (nom), 4567 (service pharmacie),
--    MAPA (code attribue), 1102 (service CHIRURGIE ORTHO).
INSERT INTO specialite (code_specialite, nom_specialite, service_id, nom_service, code_service)
SELECT v.code_specialite, v.nom_specialite, s.id, s.nom_service, s.code_service
FROM (VALUES
    ('1', 'BLOC', '54'),
    ('87909', 'NEUROLOGIE', '2'),
    ('3', 'MATERNITE', '98'),
    ('4', 'CABINET DENTAIRE', '4'),
    ('5', 'ANALYSES', '5'),
    ('6', 'SERVICE GENERAL', '6'),
    ('7', 'PEDIATRIE', '7'),
    ('8', 'RADIOLOGIE', '8'),
    ('9', 'DERMATOLOGIE', '9'),
    ('35564', 'CARDIOLOGIE', '56'),
    ('25456', 'MATERNITE', '1'),
    ('4567', 'COMPTABLE_PHARM', '3'),
    ('8526', 'MEDECIN', '76'),
    ('45568', 'INFIRMIER', '76'),
    ('2462', 'HOSPITALISATION', '76'),
    ('646', 'ORL', '75'),
    ('3233', 'ECHOGRAPHIE', '51'),
    ('2488', 'GASTRO', '55'),
    ('MAPA', 'MAPA', '56'),
    ('2501', 'URGENCE', '25'),
    ('1214', 'ENDOCRINOLOGIE', '88'),
    ('103', 'GYNECOLOGIE', '54'),
    ('1101', 'RHUMATOLOGIE', '14'),
    ('1102', 'CHIRURGIE ORTHOPEDIE', '33'),
    ('1001', 'UROLOGIE', '10'),
    ('1901', 'DIABETOLOGIE', '19'),
    ('1701', 'NEPHROLOGIE', '17'),
    ('1501', 'PNEUMOLOGIE', '15'),
    ('1103', 'CHIRURGIE', '13')
) AS v(code_specialite, nom_specialite, code_service)
LEFT JOIN service s ON s.code_service = v.code_service
ON CONFLICT (code_specialite) DO UPDATE SET
    nom_specialite = EXCLUDED.nom_specialite,
    service_id = EXCLUDED.service_id,
    nom_service = EXCLUDED.nom_service,
    code_service = EXCLUDED.code_service;

-- 3. Actes (391) : specialite_id et code_specialite resolus depuis la specialite
--    Le 4e champ est le code de specialite CSPA deduit du libelle de l'acte.
INSERT INTO acte (ref_acte, nom, prix, disponibilite, plan_sesame, personnel, specialite_id, code_specialite)
SELECT v.ref_acte, v.nom, v.prix, TRUE, FALSE, FALSE, sp.id, sp.code_specialite
FROM (VALUES
    ('1', 'CPN', 1000, '3'),
    ('2', 'CONSULTATION', 500, '8526'),
    ('3', 'CONSULTATION POST NATALE', 1000, '3'),
    ('4', 'PLANNING FAMILIAL', 1000, '3'),
    ('5', 'ACCOUCHEMENT KIT INCLU', 20600, '3'),
    ('6', 'CESARIENNE', 100000, '1'),
    ('7', 'CONSULTATION PRENATALE CPN', 500, '3'),
    ('8', 'HOSPITALISATION G P 01 JOUR', 3000, '2462'),
    ('9', 'CRECHE', 3000, '7'),
    ('10', 'AMIU', 10000, '3'),
    ('11', 'CONSULTATION POST OPERATOIRE', 3000, '1103'),
    ('5486666', 'TRI CONSULTATION INFIRMIER', 500, '2501'),
    ('13', 'CONSULTATION DENTAIRE ADULTE', 2000, '4'),
    ('14', 'CONSULTATION DENTAIRE ENFANT', 1000, '4'),
    ('15', 'EXTRACTION SIMPLE ADULTE', 3000, '4'),
    ('16', 'EXTRACTION DENTAIRE ENFANT', 1000, '4'),
    ('17', 'EXTRACTION 1 DENT DE SAGESSE', 5000, '4'),
    ('18', 'DENTINOGENE ADULTE', 10000, '4'),
    ('19', 'DENTINOGENE ENFANT', 5000, '4'),
    ('20', 'RADIO DENT', 2000, '4'),
    ('21', 'EXTRACTION CADRAN', 1000, '4'),
    ('22', 'GLYCEMIE', 1500, '5'),
    ('23', 'AZOTEMIE', 2000, '5'),
    ('24', 'CREATININEMIE', 2000, '5'),
    ('25', 'URICEMIE', 2000, '5'),
    ('26', 'CHOLESTEROL TOTAL', 2000, '5'),
    ('27', 'CHOLESTEROL HDL', 2000, '5'),
    ('28', 'RPR', 3000, '5'),
    ('29', 'TRIGLYCEIDES', 2000, '5'),
    ('30', 'PROTEINE TOTALE', 5000, '5'),
    ('31', 'FER SERIQUE', 3000, '5'),
    ('32', 'CALCEMIE', 2000, '5'),
    ('33', 'MAGNESEMIE', 2000, '5'),
    ('34', 'PHOSPHOREREMIE', 3000, '5'),
    ('35', 'CHORURE', 4000, '5'),
    ('36', 'TRANSAMINAGES TGO', 3000, '5'),
    ('37', 'TRANSAMINAGES TGP', 3000, '5'),
    ('38', 'BILURIBINE TOTAL', 2500, '5'),
    ('39', 'BILURIBINE DIRECT', 2500, '5'),
    ('40', 'HEMOGLOBINE GLYQUEE', 8000, '5'),
    ('41', 'FIBRINEMIE', 5000, '5'),
    ('42', 'BW', 3000, '5'),
    ('43', 'BAAR', 500, '5'),
    ('44', 'CONSULTATION MEDECIN ADULTE', 1500, '8526'),
    ('332457533', 'CONSULTATION MEDECIN GARDE', 2000, '2501'),
    ('5556347', 'HOSPITALISATION G P 02 JOURS', 6000, '2462'),
    ('47', 'PANSEMENT', 500, '45568'),
    ('48', 'CONSULTATION ACCEUIL ENFANT', 300, '7'),
    ('49', 'PERMANENCE', 1000, '8526'),
    ('50', 'PETITS SOINS', 300, '45568'),
    ('51', 'LATEX WALER ROSE', 4000, '5'),
    ('52', 'KAOP', 1500, '5'),
    ('53', 'FROTIS SANGUIN', 2000, '5'),
    ('54', 'PROTENURIE 24H', 2000, '5'),
    ('56', 'ALBUMINE', 1000, '5'),
    ('57', 'SUCRE', 1000, '5'),
    ('58', 'TEST DE GROSSESSE', 2000, '5'),
    ('59', 'TP', 6000, '5'),
    ('60', 'TCK', 8000, '5'),
    ('61', 'IONOGRAMME SANGUIN', 5000, '5'),
    ('62', 'NFS', 5000, '5'),
    ('63', 'VITESSE DE SEDIMENTATION', 2000, '5'),
    ('64', 'GOUTTE EPAISSE', 250, '5'),
    ('65', 'TEST EMMEL', 3000, '5'),
    ('66', 'GSRH GROUPAGE SANGAIN', 2000, '5'),
    ('67', 'TPHA', 2000, '5'),
    ('68', 'ASLO', 3000, '5'),
    ('69', 'CRP', 3000, '5'),
    ('70', 'ANTIGENE HBS', 2000, '5'),
    ('71', 'HIV', 0, '5'),
    ('72', 'WIDAL FELIX', 8000, '5'),
    ('7678', 'HOSPITALISATION 01 JOUR', 1000, '2462'),
    ('73', 'CONSULTATION PEDIATRE', 5000, '7'),
    ('74', 'CONSULTATION INFIRMIER', 1000, '45568'),
    ('75', 'VAT', 100, '45568'),
    ('76', 'NOURRISONS SAINS', 200, '7'),
    ('77', 'GROUPAGE SAGUIN', 2000, '5'),
    ('78', 'TEST DE COMBS', 5000, '5'),
    ('79', 'CULOT URINAIRE', 3000, '5'),
    ('80', 'WATER ROSE', 3000, '5'),
    ('81', 'AG HBS', 3000, '5'),
    ('84', 'HDL', 2000, '5'),
    ('85', 'LDL', 2000, '5'),
    ('86', 'PROTEINE URINAIRE', 5000, '5'),
    ('88', 'BILIBURINE TOTALE', 2500, '5'),
    ('89', 'BILIBURINE DIRECT', 2500, '5'),
    ('90', 'BILIBURINE INDIRECT', 2500, '5'),
    ('92', 'MICROALBUMINE', 8000, '5'),
    ('93', 'PROTIDEMIE', 5000, '5'),
    ('99', 'POUMON', 7500, '8'),
    ('1000', 'MAIN', 7500, '8'),
    ('101', 'POIGNE', 7500, '8'),
    ('102', 'COUDE', 7500, '8'),
    ('103', 'PIED', 7500, '8'),
    ('104', 'CHEVILLE', 7500, '8'),
    ('105', 'THORAX OSSEUX', 7500, '8'),
    ('106', 'BASSIN', 7500, '8'),
    ('107', 'HANCHE', 7500, '8'),
    ('108', 'ASP', 7500, '8'),
    ('109', 'AVANT BRAS', 7500, '8'),
    ('110', 'HUMERUS', 7500, '8'),
    ('111', 'EPAULE', 7500, '8'),
    ('112', 'JAMBE', 7500, '8'),
    ('113', 'FEMUR', 7500, '8'),
    ('114', 'CRANE', 7500, '8'),
    ('115', 'CSCHULLER', 7500, '8'),
    ('116', 'BLONDEAU', 7500, '8'),
    ('117', 'CAVUM', 7500, '8'),
    ('118', 'VESSIE SANS PREPARATION', 7500, '8'),
    ('119', 'RACHIS CERVICAL', 7500, '8'),
    ('120', 'RACHI LOMBAIRE', 7500, '8'),
    ('121', 'RACHIS DORSAL', 7500, '8'),
    ('122', 'DEFILE MAXILLAIRE', 7500, '8'),
    ('123', 'BIOPSIE CUTANNE', 5000, '9'),
    ('124', 'BIOPSIE EXERESE', 10000, '9'),
    ('125', 'ONGLE UCARNE', 10000, '9'),
    ('126', 'ABLATION CHELOIDES', 10000, '9'),
    ('127', 'CURTAGE MOLLUSCUM', 2000, '9'),
    ('128', 'ACIDE TRICHOROACETIQUE', 1000, '9'),
    ('129', 'AZOTE LIQUIDE', 5000, '9'),
    ('130', 'ELECTROCOAGULATION', 10000, '9'),
    ('131', 'ALERGO', 15000, '9'),
    ('132', 'IST', 500, '9'),
    ('133', 'ECHOGRAPHIE', 10000, '3233'),
    ('258754875', 'CHOLESTEROL LDL', 2000, '5'),
    ('322333', 'SOINS 6000', 8000, '45568'),
    ('5585888', 'ECHOGRAPHIE HOSPITALISE', 5000, '3233'),
    ('555854', 'SOINS 1000F', 1000, '45568'),
    ('5245857844', 'CONSUTATION DERMATO', 5000, '9'),
    ('325558', 'CONSULTATION WEKEND', 5000, '2501'),
    ('6555844', 'CONSULTATION CARDIOLOGIE', 5000, '35564'),
    ('6565885', 'E C G', 5000, '35564'),
    ('9984665', 'HOSPITALISATION G P 03 JOURS', 9000, '2462'),
    ('8469', 'HOSPITALISATION G P 04 J OURS', 12000, '2462'),
    ('3545', 'HOSPITALISATION G P 05 JOURS', 15000, '2462'),
    ('6456', 'HOSPITALISATION G P 06 JOURS', 18000, '2462'),
    ('5633', 'HOSPITALISATION G P 07 JOURS', 21000, '2462'),
    ('4566', 'HOSPITALISATIONS', 5000, '2462'),
    ('4645', 'HOSPITALISATION CRECHE 2JOUR', 6000, '7'),
    ('35457', 'HOSPITALISATION CRECHE 3JOURS', 9000, '7'),
    ('56674', 'HOSPITALISATION CRECHE 4JOURS', 12000, '7'),
    ('565137', 'HOSPITALISATION CRECHE 5JOURS', 15000, '7'),
    ('548745233', 'HOSPITALISATION CRECHE 6JOURS', 18000, '7'),
    ('97365', 'HOSPITALISATION CRECHE 7JOURS', 21000, '7'),
    ('35122', 'HOSPITALISATION 02 JOURS SIMPLE', 6000, '2462'),
    ('312321', 'HOSPITALISATION CAB A 2 01 JOURS', 6000, '2462'),
    ('4565', 'HOSPITALISATION 04 JOURS SIMPLE', 12000, '2462'),
    ('4255', 'HOSPITALISATION 05 JOURS SIMPLE', 15000, '2462'),
    ('42444', 'HOSPITALISATION 06 JOURS SIMPLE', 18000, '2462'),
    ('555655', 'HOSPITALISATION 0 7 JOURS SIMPLE', 21000, '2462'),
    ('12455', 'HOSPITALISATION 08 JOURS SIMPLE', 24000, '2462'),
    ('15544', 'HOSPITALISATION 09 JOURS SIMPLE', 27000, '2462'),
    ('2244', 'HOSPITALISATION 10 JOURS SIMPLE', 30000, '2462'),
    ('535111', 'ACIDE URIQUE', 2000, '5'),
    ('558574', 'CONSLTATION SAGE FEMME', 1000, '3'),
    ('22454', 'CONSULTATION DIABETE', 5000, '1901'),
    ('22315', 'DIABETE OUVERTURE DOSSIER', 3000, '1901'),
    ('345552', 'FORCEPS', 15000, '3'),
    ('22142', 'CESARIENNE PROPHILACTIQUE', 50000, '1'),
    ('112555', 'CONSULTION ENFANT', 100, '7'),
    ('174814', 'VACCINATION', 200, '45568'),
    ('5656454', 'SOINS 5000', 5000, '45568'),
    ('8345', 'EXTRACTION DENTAIRE 2 ENFANT', 2000, '4'),
    ('8756656', 'EXTRACTION DENTAIRE 3 ENFANT', 3000, '4'),
    ('554444', 'GLYCEMIE CAPILAIRE', 1500, '5'),
    ('54885574', 'VALEROSE', 3000, '5'),
    ('22111', 'GLYCEMIE 2HEURES APRES', 1000, '5'),
    ('325564', '2 DENTS DE SAGESSE', 15000, '4'),
    ('85221', '3 DENTS DE SAGESSE', 20000, '4'),
    ('84566', '4 DENTS DE SAGESSE', 25000, '4'),
    ('76252', '5 DENT DE SAGESSE', 30000, '4'),
    ('5646548', 'EXTRACTION DE DEUX DENTS ADULTE', 6000, '4'),
    ('9355552', 'EXTRACTION DE TROIS DENTS ADULTE', 3000, '4'),
    ('85245655', 'EXTRACTION DE QUATRE ADULTE', 12000, '4'),
    ('25565', 'CONSLTATION DOC BADIANE', 2000, '8526'),
    ('85243', 'CONSULTATION DOC THIOYE', 2000, '8526'),
    ('32551', 'CONSLTATION DOC FALL', 2000, '8526'),
    ('552', 'ECHOGRAPHIE URGENCE', 5000, '3233'),
    ('8512', 'OBSTETRICALE', 12500, '3233'),
    ('23555', 'CONSLTATION PRE ANESTHESIQUE', 5000, '1'),
    ('65411', 'ACCOUCHEMENT SIMPLE', 7500, '3'),
    ('5455', 'CONSULTATION SAGE FEMME', 500, '3'),
    ('886', 'CONSLTATION POST NATAL', 1000, '3'),
    ('8851', 'CONSLTATION PRE NATAL', 1000, '3'),
    ('54554', 'PLANING FAMILIALE', 500, '3'),
    ('55211', 'CONSULTATION GYNECOLOGIE', 5000, '103'),
    ('65512', 'VACCINATION DES ENFANTS', 200, '7'),
    ('5241', 'VACCINATION FEMMES ENCEINTES', 200, '3'),
    ('12', 'PERMANENCE CONS SAGE FEMME', 1000, '3'),
    ('150', 'RADIO DENT EXTERNE', 5000, '4'),
    ('145', 'ACCOUCHEMENT AVEC ANESTHESIE PERIDURAL', 50000, '3'),
    ('1456', 'VPA PROPHYLACTIQUE ET PROGRAMME REGLE', 10000, '1'),
    ('1235', 'CERCLAGE DU COL', 30000, '1'),
    ('0213', 'EXTRATION DENT ENCLAVEE', 10000, '4'),
    ('01254', 'IVA IVL', 5000, '45568'),
    ('12JHF', 'BRAS', 7500, '8'),
    ('3654899', 'GENOU', 7500, '8'),
    ('698753', 'THORAX PROFIL', 5000, '8'),
    ('369741', 'LOMBAIRE FACE', 7500, '8'),
    ('2587469', 'LOMBAIRE PROFIL', 7500, '8'),
    ('789456', 'CERVICAL', 5000, '8'),
    ('123654', 'MAMMOGRAPHIE', 30000, '8'),
    ('9563214', 'ECHO MAMMAIRE', 15000, '3233'),
    ('357951', 'HSG SANS PRODUIT', 40000, '8'),
    ('214587', 'UCR SANS PRODUIT', 40000, '8'),
    ('654894', 'T OG D SANS PRODUIT', 40000, '8'),
    ('3214789', 'LAVEMENT BARYTE SANS PRODUIT', 40000, '8'),
    ('258974', 'UIV SANS PRODUIT', 40000, '8'),
    ('701', 'EXAMEN SOUS VALVE', 15000, '103'),
    ('702', 'HYSTERECTOMIE', 150000, '1'),
    ('703', 'TICKET BLOC HYTERCTOMIE', 90000, '1'),
    ('123456', 'ABCES DU CLITORIS', 30000, '1'),
    ('1268766', 'ECHOGRAPHIE OBS SOCIAL', 4000, '3233'),
    ('402445', 'GLYCEMIE POST PRANDIALE', 1500, '5'),
    ('657878', 'CONSULTATION NEUROLOGIE', 5000, '87909'),
    ('5875456', 'EXTRACTION DENT INCLUSE', 10000, '4'),
    ('777545', 'EXTRACTION DENT DE SAGESSE', 5000, '4'),
    ('7233', 'ECOCEUR', 15000, '35564'),
    ('589863', 'HOSPITALISATION GP', 3000, '2462'),
    ('897344', 'CONSLTATION MEDECIN ENFANT', 1000, '7'),
    ('5677767', 'CONSLTATION TRI ENFANT', 500, '7'),
    ('25948', 'TRI', 500, '2501'),
    ('9532', 'E C G NEUROLOGIE', 7500, '87909'),
    ('7873', 'HOSPITALISATION CAB INDU 01 JOUR', 10000, '2462'),
    ('686435', 'CONSULTATION TRI ADULE JOURNEE', 500, '2501'),
    ('68623', 'CONSLTATION TRI GARDE', 500, '2501'),
    ('9655', 'CONSLTATION DIABETE', 2000, '1901'),
    ('7366', 'HOSPITALISATION CAB INDU 02 JOURS', 20000, '2462'),
    ('6853', 'HOSPITALISATION CAB INDU 03 JOURS', 30000, '2462'),
    ('73939', 'HOSPITALISATION CAB INDU 04 JOURS', 40000, '2462'),
    ('973323', 'HOSPITALISATION CAB INDU 05 JOURS', 50000, '2462'),
    ('7O3', 'HOSPITALISATION CAB INDU 06 JOURS', 60000, '2462'),
    ('54333', 'HOSPITALISATION CAB INDU 07JOURS', 70000, '2462'),
    ('86545', 'PANSEMENT PODO', 1000, '1901'),
    ('397972', 'CONSLTATION ORL', 5000, '646'),
    ('88550', 'CURTAGE', 5000, '4'),
    ('8759', 'DETARTAGE', 10000, '4'),
    ('343', 'RADIO RETRO ALVEOLAIRE', 10000, '4'),
    ('8384', 'TRAITEMENT DENT DE LAIT', 5000, '4'),
    ('54688', 'CONSLTATION CARDIOLOGIE', 3000, '35564'),
    ('22319', 'TRAITEMENT ENDODONTIQUE', 10000, '4'),
    ('6674', 'CPON', 500, '3'),
    ('86345', 'MYOMECTOMIE', 150000, '1'),
    ('9987', 'KYSTECTOMIE', 150000, '1'),
    ('4553', 'MASTECTOMIE PLUS CURTAGE AUXILLAIRE', 150000, '1'),
    ('786', 'OPERATION NODULE DU SEIN', 50000, '1'),
    ('78346', 'VISITE PRE ANESTHESIE', 5000, '1'),
    ('66474', 'OPERATION REPRISE DE PERINEE', 50000, '1'),
    ('66567', 'CURE DE BARTHOLINITE', 50000, '1'),
    ('5464', 'EXTTRACTION 2 DENT ADULTE', 6000, '4'),
    ('5656787', 'EXTRACTION SIMPLE ENFANT', 1000, '4'),
    ('8787454', 'EXTRACTION 2 DENT ENFANT', 2000, '4'),
    ('797989', 'EXTRACTION 5 DENT ENFANT', 5000, '4'),
    ('897454', 'PROTHESE DENTAIRE 14 DENT', 75000, '4'),
    ('874252', 'PROTHESE DENTAIRE 01 DENT', 15000, '4'),
    ('2112', 'PROTHESE DENTAIRE 05 DENT', 35000, '4'),
    ('32141', 'PROTHESE DENTAIRE 06 DENTS', 40000, '4'),
    ('243', 'PROTHESE DENTAIRE 07 DENTS', 45000, '4'),
    ('475', 'PROTHESE DENTAIRE 08 DENT', 50000, '4'),
    ('45811', 'TRAITEMENT DENTINOGENE AMALGAME', 10000, '4'),
    ('465654', 'CONSULTATION DERMATOLOGIE', 5000, '9'),
    ('8484', 'ABDOMINALE', 12500, '3233'),
    ('874564161', 'ABDOMINO PELVIENNE', 15000, '3233'),
    ('95125', 'DOPPLER CARDIAQUE', 30000, '3233'),
    ('951155', 'MAMAIRE', 15000, '3233'),
    ('9255', 'PELVIENNE', 12500, '3233'),
    ('92545844', 'TYROIDIENNE', 15000, '3233'),
    ('5621444', 'URINAIRE', 15000, '3233'),
    ('848746', 'CARNET DE SANTE', 2000, '6'),
    ('921251', 'CURAGE', 10000, '1'),
    ('954665', 'HOSPITALISATION G P 08 JOURS', 24000, '2462'),
    ('8686', 'HOSPITALISATION G P 09 JOURS', 27000, '2462'),
    ('961465', 'HOSPITALISATION G P 10 JOURS', 30000, '2462'),
    ('5412', 'CONSULTATION GARDE', 500, '2501'),
    ('4546545', 'CONSULTATION MEDECIN', 2000, '8526'),
    ('3112', 'HOPITALISATION 3 JOURS SIMPLE', 0, '2462'),
    ('656444', 'HOSPITALISATION 01 JOURS SIMPLE', 3000, '2462'),
    ('0132154', 'HOSPITALISATION CAB A 2 02 JOURS', 12000, '2462'),
    ('454577', 'HOSPITALISATION CAB A 2 03 JOURS', 18000, '2462'),
    ('35458', 'HOSPITALISATION CAB A 2 04 JOURS', 24000, '2462'),
    ('6663', 'HOSPITALISATION CAB A 2 06 JOURS', 36000, '2462'),
    ('212415', 'HOSPITALISATION CAB A 2 05 JOURS', 30000, '2462'),
    ('3012512', 'HOSPITALISATION CAB A 2 07 JOURS', 42000, '2462'),
    ('2011', 'INJECTION', 500, '45568'),
    ('201122', 'MISE EN OBSERVATION', 1000, '2462'),
    ('320121', 'OUVERTURE DOSSIER DIABETIQUE', 5000, '1901'),
    ('30022', 'CONSULTATION ORL', 5000, '646'),
    ('210022', 'ALIMENTATION NUTRITIONNELLE', 300, '6'),
    ('201322', 'CONSULTATION ENFANT GARDE', 500, '7'),
    ('202154', 'CONSULTATION ENFANT JOURNEE', 500, '7'),
    ('212000212', 'PESAGE', 200, '7'),
    ('543200', 'VACCINATION PEDIATRIE', 200, '7'),
    ('120012121', 'BRUILLE', 2000, '9'),
    ('200121', 'CAPILAIRE', 500, '5'),
    ('21054451', 'CRACHAT', 0, '5'),
    ('215400', 'ECBU', 1500, '5'),
    ('1245458', 'GAMMA GT', 5000, '5'),
    ('654014', 'PROTEINE DES 24H', 5000, '5'),
    ('2101212', 'RUBEOLE', 5000, '5'),
    ('51012125', 'TE', 1500, '5'),
    ('54054415', 'TOXOPLASMOSE', 5000, '5'),
    ('9521021', 'TRANSAMINASES', 3000, '5'),
    ('5442127', 'VS', 1000, '5'),
    ('9802456', 'CORPS CETONIQUE', 1000, '5'),
    ('PH2', 'PROTHESE DENTAIRE 02 DENT', 20000, '4'),
    ('325565', 'RPR MATERNITE', 5000, '5'),
    ('325566', 'TPHA MATERNITE', 1500, '5'),
    ('325567', 'HOSPITALISATION 03 JOURS SIMPLE', 9000, '2462'),
    ('874255', 'PROTHESE DENTAIRE 04 DENT', 30000, '4'),
    ('874256', 'PROTHESE DENTAIRE 03 DENT', 25000, '4'),
    ('111111112', 'CONSULTATION UROLOGIE', 5000, '1001'),
    ('01255', 'EVACUATION AMBULANCE', 10000, '6'),
    ('01256', 'MORGUE 01 JOUR 24H', 3000, '6'),
    ('01257', 'MORGUE 02 JOURS 48H', 6000, '6'),
    ('01258', 'MORGUE 03 JOURS 72H', 9000, '6'),
    ('01259', 'MORGUE 04 JOURS 96H', 12000, '6'),
    ('01260', 'MORGUE 05 JOURS 120H', 15000, '6'),
    ('03501', 'I P S PIED DIABETIQUE', 5000, '1901'),
    ('255555', 'PSA TOTAL', 10000, '5'),
    ('252225222', 'CONSULTATION NEPHROLOGIE', 5000, '1701'),
    ('6555845', 'CONSULTATION GASTRO', 5000, '2488'),
    ('6555846', 'F O G D', 30000, '2488'),
    ('6555847', 'ANURECTOSCOPIE', 40000, '2488'),
    ('6555848', 'RECTOSCOPIE', 40000, '2488'),
    ('222', 'TICKET CMU', 2000, '6'),
    ('25101212', 'CONSULTATION PNEUMOLOGIE', 5000, '1501'),
    ('897348', 'CONSULTATION RHUMATOLOGIE', 5000, '1101'),
    ('210029', 'BANDELETTE URINAIRE', 500, '5'),
    ('1218', 'CONSEILLE DE REGIME', 1000, '1901'),
    ('CARDIOLOGUE', 'MAPA', 30000, 'MAPA'),
    ('CONS PIED DIABETO', 'CHIRURGIE 1', 10000, '1103'),
    ('CHIRUGIE', 'PETITE CHIRURGIE 2', 20000, '1103'),
    ('1216', 'SPIROMETRE', 20000, '1501'),
    ('01279', 'PETITE CHIRURGIE 3', 30000, '1103'),
    ('235242', 'PETITE CHIRURGIE 4', 40000, '1103'),
    ('1245478', 'PETITE CHIRURGIE1', 10000, '1103'),
    ('3221', 'PROTHESE DENTAIRE 9 DENT', 55000, '4'),
    ('3222', 'PROTHESE DENTAIRE 10DENT', 60000, '4'),
    ('3223', 'PRTHESE DENTAIRE 11 DENT', 65000, '4'),
    ('3224', 'PROTHESE DENTAIRE 12 DENT', 70000, '4'),
    ('3324', 'PROTHESE DENTAIRE 13 DENT', 75000, '4'),
    ('3322', 'UNIMAXILLAIRE', 75000, '4'),
    ('3344', 'BIMAX', 150000, '4'),
    ('4142', 'COMPOSITE', 10000, '4'),
    ('2321', 'DETARTRAGE', 10000, '4'),
    ('95126', 'DOPPLER TESTICULE', 20000, '3233'),
    ('95127', 'DOPPLER MEMBRE INFERIEUR TSA', 40000, '3233'),
    ('95128', 'ECHOGRAPHIE MUSCULAIE EPAULE COUDE GENOU', 15000, '3233'),
    ('14092020', 'TDR ASLO', 2000, '5'),
    ('25011', 'HOSPITALISATION JOUR MISE EN OBSERVATION', 10000, '2462'),
    ('25012', 'KIT SONDE URINAIRE', 10000, '6'),
    ('25013', 'KIT SONDE NASOGASTRIQUE', 10000, '6'),
    ('25014', 'KIT SONDE D ASPIRATION', 10000, '6'),
    ('25015', 'URGENCE HOSPITALISATION 1 JOUR', 10000, '2501'),
    ('25016', 'URGENCE HOSPITALISATION 2 JOURS', 20000, '2501'),
    ('25017', 'URGENCE HOSPITALISATION 3 JOURS', 30000, '2501'),
    ('25018', 'URGENCE HOSPITALISATION 4 JOURS', 40000, '2501'),
    ('25019', 'URGENCE HOSPITALISATION 5 JOURS', 50000, '2501'),
    ('250110', 'URGENCE HOSPITALISATION 6 JOURS', 60000, '2501'),
    ('250111', 'URGENCE HOSPITALISATION 7 JOURS', 70000, '2501'),
    ('250112', 'URGENC CONSULTATION MEDECIN', 5000, '2501'),
    ('6555849', 'COLOSCOPIE', 60000, '2488'),
    ('250113', 'URGENCE KIT HOSPITALISATION', 10000, '2501'),
    ('250114', 'URGENCE ECG', 7500, '2501'),
    ('250115', 'KIT PONCTION', 10000, '6'),
    ('250116', 'KIT OXYGENATIN', 10000, '6'),
    ('11031', 'CONSULTATION CHIRURGIE', 5000, '1103'),
    ('11021', 'CONSULTATION CHIRURGIE ORTHO', 5000, '1102'),
    ('11022', 'ATELLE PLATRE', 8000, '1102'),
    ('11023', 'PLATRE CIRCULAIRE', 10000, '1102'),
    ('11024', 'EXTERESE SOUS A L', 20000, '1103'),
    ('1031', 'CONSULTATION GYNECO DR SECK', 5000, '103'),
    ('1032', 'CONSULTATION GYNECO DR DIOP', 5000, '103'),
    ('1033', 'CONSULTATION GYNECO DR CISSE', 5000, '103'),
    ('1009202501', 'PANEL HEPATIE B', 6000, '5'),
    ('23102025', 'PARTIE MOLLE', 15000, '8'),
    ('2410202501', 'SORTIE AMBULANCE', 10000, '6'),
    ('2410202502', 'SORTIE AMBULANCE 2', 20000, '6'),
    ('2410202503', 'SORTIE AMBULANCE 3', 30000, '6'),
    ('2410202504', 'SORTIE AMBULANCE 4', 40000, '6'),
    ('2410202505', 'SORTIE AMBULANCE 05', 50000, '6'),
    ('2410202506', 'SORTIE AMBULANCE 6', 60000, '6'),
    ('2410202507', 'SORTIE AMBULANCE 07', 70000, '6'),
    ('2410202508', 'SORTIE AMBULANCE 8', 80000, '6'),
    ('2410202509', 'SORTIE AMBULANCE 09', 90000, '6'),
    ('2410202510', 'SORTIE AMBULANCE 10', 100000, '6'),
    ('1219', 'LAVAGE OREIL', 5000, '646'),
    ('1214', 'ENDOCRINO', 5000, '1214'),
    ('1215', 'CONSIULTATION ENDOCRINOLOGIE', 5000, '1214'),
    ('255556', 'T4', 10000, '5'),
    ('255557', 'TSH', 10000, '5')
) AS v(ref_acte, nom, prix, code_specialite)
LEFT JOIN specialite sp ON sp.code_specialite = v.code_specialite
ON CONFLICT (ref_acte) DO UPDATE SET
    nom = EXCLUDED.nom,
    prix = EXCLUDED.prix,
    disponibilite = EXCLUDED.disponibilite,
    plan_sesame = EXCLUDED.plan_sesame,
    personnel = EXCLUDED.personnel,
    specialite_id = EXCLUDED.specialite_id,
    code_specialite = EXCLUDED.code_specialite;

-- 4. Types d'exonerants (4) utilises par CSPA
INSERT INTO type_exonerant (libelle)
SELECT v.libelle
FROM (VALUES ('SOCIAL'), ('IMP'), ('MUTUELLE DE SANTE'), ('PROGRAMME ETAT')) AS v(libelle)
WHERE NOT EXISTS (
    SELECT 1 FROM type_exonerant t WHERE lower(trim(t.libelle)) = lower(trim(v.libelle))
);

-- 5. Exonerants (42) : type_exonerant_id resolu depuis le libelle du type
INSERT INTO exonerant (nom, prenom, adresse, type_exonerant_id, solide, limite, seuil, p_j,
                        afficher_matricule, disponibilite, pourcentage, taux_majoration, prix_paf)
SELECT v.nom, v.prenom, v.adresse, t.id, 0, 0, 0, FALSE, FALSE, TRUE, v.pourcentage, NULL, NULL
FROM (VALUES
    ('CAS SOCIAL 50%', NULL, NULL, 'SOCIAL', 50),
    ('PERSONNEL', NULL, NULL, 'SOCIAL', 100),
    ('DAKAR DEM DIK', NULL, NULL, 'IMP', 80),
    ('PAMECAS 70%', NULL, NULL, 'MUTUELLE DE SANTE', 70),
    ('MGES 100%', NULL, NULL, 'MUTUELLE DE SANTE', 100),
    ('MGES 50%', NULL, NULL, 'MUTUELLE DE SANTE', 50),
    ('MUSABUT 100%', NULL, NULL, 'MUTUELLE DE SANTE', 100),
    ('MUSABUT 30%', NULL, NULL, 'MUTUELLE DE SANTE', 30),
    ('MUSABUT 50%', NULL, NULL, 'MUTUELLE DE SANTE', 50),
    ('MSTN 100%', NULL, NULL, 'MUTUELLE DE SANTE', 100),
    ('CMU 100%', NULL, NULL, 'PROGRAMME ETAT', 100),
    ('WEUR WEURLE 80%', NULL, NULL, 'MUTUELLE DE SANTE', 80),
    ('CAS SOCIAL 25%', NULL, NULL, 'SOCIAL', 25),
    ('CAS SOCIAL 100%', NULL, NULL, 'SOCIAL', 100),
    ('TRANSVIE 70%', NULL, NULL, 'MUTUELLE DE SANTE', 70),
    ('MUTELLE A S P 50%', NULL, 'CITE KEUR GORGUI', 'MUTUELLE DE SANTE', 50),
    ('MUTELLE A S P 80%', NULL, 'CITE KEUR GORGUI', 'MUTUELLE DE SANTE', 80),
    ('MUSCAPO PATTE D OIE 80%', NULL, NULL, 'MUTUELLE DE SANTE', 80),
    ('AND FAJJU PLLES ASS 80%', NULL, NULL, 'MUTUELLE DE SANTE', 80),
    ('JAPALE NJABOOT YI (Z 4 )', NULL, NULL, 'MUTUELLE DE SANTE', 80),
    ('FEBAR JAPPO FAJU (ZONE 1) 80%', NULL, NULL, 'MUTUELLE DE SANTE', 80),
    ('MAME ABDOU AZIZ SY DABAKH( Z2)', NULL, NULL, 'MUTUELLE DE SANTE', 80),
    ('SANTE POUR TOUS 80%', NULL, 'PATTE DOI', 'MUTUELLE DE SANTE', 80),
    ('MUTUELLE DE SANTE SONATEL 80%', NULL, NULL, 'MUTUELLE DE SANTE', 80),
    ('MUTUELLE DE SANTE SONATEL 60%', NULL, NULL, 'MUTUELLE DE SANTE', 60),
    ('IPM UBI PHARMA SENEGAL', NULL, 'DAKAR', 'IMP', 80),
    ('MUTUELLE DE SANTE DE ENTREPRISE', 'MSE 80%', 'RUFISQUE', 'MUTUELLE DE SANTE', 80),
    ('IPM INTER ENTREPRISES', 'TARA', '902, IMMEUBLE NDEYE SOKHNA POINT E', 'IMP', 80),
    ('IPM', 'SANTE PLUS', 'HLM RUFISQUE DAKAR', 'IMP', 80),
    ('MUTUELLE ALLIANCE NATIONALE DES', 'MUTUELLE DE SANTE ANCS', 'CITE KEUR GORGUI, VILLA R 41', 'MUTUELLE DE SANTE', 80),
    ('IPM AIR NOUVEL', NULL, '49 RUE RAFFANEL X ABDOU KARIM BOURGI', 'IMP', 80),
    ('IPM RIDWAN', NULL, 'LOT N°20, CITE ARTP KEUR YOFF', 'IMP', 80),
    ('IPM SURA', NULL, 'AMITIE 3, VILLA 4435 VDN', 'IMP', 80),
    ('MUTUELLE DE SANTE DEPARTEMENTALE', NULL, 'GUEDIAWAYE QUARTIER NIMYATT', 'MUTUELLE DE SANTE', 80),
    ('MUTELLE SOCIALE NATIONALE DES A', 'MSNAS', 'LIBERTE EXTENSION, LOT N°241', 'MUTUELLE DE SANTE', 80),
    ('IPM DOOLE NDJABOOT', NULL, 'KM 3 ROUTE DERUFISQUE DERRIERE SODIPHARM', 'IMP', 80),
    ('IPM DU PERSONNEL DE LA POSTE', NULL, 'DIRECTION GENERALE DE LA POSTE', 'IMP', 80),
    ('IPM IEPS', 'PERSONNELS SANTE', 'SICAP MERMOZ 2EME PORTE', 'IMP', 80),
    ('ASKIA ASSURANCES', NULL, '40 RUE CARNOT X RUE ST MICHEL', 'IMP', 80),
    ('IPM FADIOU', NULL, 'SICAP KARACK LOT N+02/B', 'IMP', 80),
    ('TOTAL', 'SENEGAL LAGTS', NULL, 'IMP', 80),
    ('AFIYAH', 'IPM', '33 821 45 59', 'IMP', 80)
) AS v(nom, prenom, adresse, type_libelle, pourcentage)
JOIN type_exonerant t ON lower(trim(t.libelle)) = lower(trim(v.type_libelle))
WHERE NOT EXISTS (
    SELECT 1 FROM exonerant e
    WHERE lower(trim(e.nom)) = lower(trim(v.nom))
      AND coalesce(lower(trim(e.prenom)), '') = coalesce(lower(trim(v.prenom)), '')
);

-- 6. Verification
-- Attendu sur une base CSPA sans ces donnees (avec le service et la specialite ADMIN d'init-admin.sql) :
--   services 30, specialites 30, actes 391, actes_sans_specialite 0, exonerants 42,
--   exonerants_sans_type 0, types_exonerant 4, specialites_sans_service 0, services_laboratoire 1.
SELECT (SELECT count(*) FROM service)    AS services,
       (SELECT count(*) FROM specialite) AS specialites,
       (SELECT count(*) FROM acte)       AS actes,
       (SELECT count(*) FROM acte WHERE specialite_id IS NULL) AS actes_sans_specialite,
       (SELECT count(*) FROM exonerant)  AS exonerants,
       (SELECT count(*) FROM exonerant WHERE type_exonerant_id IS NULL) AS exonerants_sans_type,
       (SELECT count(*) FROM type_exonerant) AS types_exonerant,
       (SELECT count(*) FROM specialite WHERE service_id IS NULL) AS specialites_sans_service,
       (SELECT count(*) FROM service WHERE laboratoire) AS services_laboratoire;

COMMIT;
