-- ================================================================
-- NEGY NEMZET UTAZASI IRODA - AVATAR EXPEDICIOK
-- Adatbazis: negy_nemzet_utazasi_iroda
-- Cel: asztali es webes alkalmazas kozos adatbazisa
-- Javasolt szerver: MySQL 8.0.16+ vagy MariaDB 10.6+
-- Karakterkeszlet: utf8mb4
-- A fajl ujraimportalaskor a projekt tablait es tesztadatait ujraepiti.
-- ================================================================

CREATE DATABASE IF NOT EXISTS negy_nemzet_utazasi_iroda
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE negy_nemzet_utazasi_iroda;

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

DROP TABLE IF EXISTS fizetesek;
DROP TABLE IF EXISTS foglalas_szolgaltatasok;
DROP TABLE IF EXISTS foglalas_resztvevok;
DROP TABLE IF EXISTS foglalasok;
DROP TABLE IF EXISTS utazas_munkatarsak;
DROP TABLE IF EXISTS utazas_kozlekedesi_modok;
DROP TABLE IF EXISTS utazasok;
DROP TABLE IF EXISTS csomag_szolgaltatasok;
DROP TABLE IF EXISTS szolgaltatasok;
DROP TABLE IF EXISTS csomag_kozlekedesi_modok;
DROP TABLE IF EXISTS csomag_uticelok;
DROP TABLE IF EXISTS utazasi_csomagok;
DROP TABLE IF EXISTS munkatarsak;
DROP TABLE IF EXISTS ugyfelek;
DROP TABLE IF EXISTS penznemek;
DROP TABLE IF EXISTS kozlekedesi_modok;
DROP TABLE IF EXISTS utazasi_kategoriak;
DROP TABLE IF EXISTS uticelok;
DROP TABLE IF EXISTS regiok;
DROP TABLE IF EXISTS nemzetek;

SET FOREIGN_KEY_CHECKS = 1;

-- 1. A negy nemzet alapadatai
CREATE TABLE nemzetek (
  nemzet_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nev VARCHAR(60) NOT NULL UNIQUE,
  leiras TEXT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 2. Egy nemzethez tobb regio tartozhat
CREATE TABLE regiok (
  regio_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nemzet_id BIGINT UNSIGNED NOT NULL,
  nev VARCHAR(80) NOT NULL,
  leiras TEXT NULL,
  UNIQUE KEY uq_regio_nemzet_nev (nemzet_id, nev),
  CONSTRAINT fk_regiok_nemzet FOREIGN KEY (nemzet_id)
    REFERENCES nemzetek(nemzet_id) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 3. Konkret varosok, tajegysegek es latogathato helyszinek
CREATE TABLE uticelok (
  uticel_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  regio_id BIGINT UNSIGNED NOT NULL,
  nev VARCHAR(100) NOT NULL,
  ismertetes TEXT NULL,
  nehezsegi_szint ENUM('konnyu','kozepes','nehez') NOT NULL DEFAULT 'konnyu',
  UNIQUE KEY uq_uticel_regio_nev (regio_id, nev),
  CONSTRAINT fk_uticelok_regio FOREIGN KEY (regio_id)
    REFERENCES regiok(regio_id) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 4. A dokumentacioban szereplo negy utazasi kategoria
CREATE TABLE utazasi_kategoriak (
  kategoria_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nev VARCHAR(40) NOT NULL UNIQUE,
  jellemzes VARCHAR(255) NOT NULL,
  elony VARCHAR(255) NULL,
  hatrany VARCHAR(255) NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 5. Kozlekedesi modok: egy csomag/utazas tobb modot is hasznalhat
CREATE TABLE kozlekedesi_modok (
  kozlekedesi_mod_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nev VARCHAR(80) NOT NULL UNIQUE,
  tipus ENUM('foldi','vizi','legi') NOT NULL,
  leiras TEXT NULL,
  korlatozott_kapacitas TINYINT(1) NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 6. Kozeos valuta: 1 ezust = 100 rez, 1 arany = 100 ezust
CREATE TABLE penznemek (
  penznem_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  kod CHAR(3) NOT NULL UNIQUE,
  nev VARCHAR(20) NOT NULL UNIQUE,
  valtas_rezben DECIMAL(12,2) NOT NULL,
  CHECK (valtas_rezben > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 7. Munkatarsak, idegenvezetok es kiserok
CREATE TABLE munkatarsak (
  munkatars_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  vezeteknev VARCHAR(60) NOT NULL,
  keresztnev VARCHAR(60) NOT NULL,
  beosztas VARCHAR(80) NOT NULL,
  email VARCHAR(120) NULL UNIQUE,
  telefon VARCHAR(30) NULL,
  aktiv TINYINT(1) NOT NULL DEFAULT 1
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 8. Az iroda altal kinalt utazasi csomagok
CREATE TABLE utazasi_csomagok (
  csomag_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  kategoria_id BIGINT UNSIGNED NOT NULL,
  nev VARCHAR(120) NOT NULL UNIQUE,
  leiras TEXT NOT NULL,
  idotartam_nap SMALLINT UNSIGNED NOT NULL,
  ar_fonkent DECIMAL(10,2) NOT NULL,
  penznem_id BIGINT UNSIGNED NOT NULL,
  max_letszam SMALLINT UNSIGNED NULL,
  aktiv TINYINT(1) NOT NULL DEFAULT 1,
  CHECK (idotartam_nap > 0),
  CHECK (ar_fonkent >= 0),
  CHECK (max_letszam IS NULL OR max_letszam > 0),
  CONSTRAINT fk_csomag_kategoria FOREIGN KEY (kategoria_id)
    REFERENCES utazasi_kategoriak(kategoria_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_csomag_penznem FOREIGN KEY (penznem_id)
    REFERENCES penznemek(penznem_id) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 9. A csomag utvonalanak allomasai, sorrendben
CREATE TABLE csomag_uticelok (
  csomag_id BIGINT UNSIGNED NOT NULL,
  sorrend SMALLINT UNSIGNED NOT NULL,
  uticel_id BIGINT UNSIGNED NOT NULL,
  szerep ENUM('kiindulopont','koztes_allomas','celallomas') NOT NULL,
  megjegyzes VARCHAR(255) NULL,
  PRIMARY KEY (csomag_id, sorrend),
  CONSTRAINT fk_csomag_uticel_csomag FOREIGN KEY (csomag_id)
    REFERENCES utazasi_csomagok(csomag_id) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_csomag_uticel_uticel FOREIGN KEY (uticel_id)
    REFERENCES uticelok(uticel_id) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 10. Egy csomaghoz tobb kozlekedesi mod rendelheto
CREATE TABLE csomag_kozlekedesi_modok (
  csomag_id BIGINT UNSIGNED NOT NULL,
  kozlekedesi_mod_id BIGINT UNSIGNED NOT NULL,
  megjegyzes VARCHAR(255) NULL,
  PRIMARY KEY (csomag_id, kozlekedesi_mod_id),
  CONSTRAINT fk_csomag_kozlekedes_csomag FOREIGN KEY (csomag_id)
    REFERENCES utazasi_csomagok(csomag_id) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_csomag_kozlekedes_mod FOREIGN KEY (kozlekedesi_mod_id)
    REFERENCES kozlekedesi_modok(kozlekedesi_mod_id) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 11. Kulon megvasarolhato vagy csomagba foglalt szolgaltatasok
CREATE TABLE szolgaltatasok (
  szolgaltatas_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nev VARCHAR(120) NOT NULL UNIQUE,
  tipus ENUM('szallas','program','idegenvezeto','etkezes','felszereles','kiseret','egyeb') NOT NULL,
  leiras TEXT NULL,
  ar DECIMAL(10,2) NOT NULL DEFAULT 0,
  penznem_id BIGINT UNSIGNED NOT NULL,
  ar_egyseg VARCHAR(30) NOT NULL DEFAULT 'fo',
  aktiv TINYINT(1) NOT NULL DEFAULT 1,
  CHECK (ar >= 0),
  CONSTRAINT fk_szolgaltatas_penznem FOREIGN KEY (penznem_id)
    REFERENCES penznemek(penznem_id) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 12. Megadja, mely szolgaltatasok tartoznak egy csomaghoz
CREATE TABLE csomag_szolgaltatasok (
  csomag_id BIGINT UNSIGNED NOT NULL,
  szolgaltatas_id BIGINT UNSIGNED NOT NULL,
  benne_van_az_arban TINYINT(1) NOT NULL DEFAULT 0,
  valaszthato TINYINT(1) NOT NULL DEFAULT 1,
  megjegyzes VARCHAR(255) NULL,
  PRIMARY KEY (csomag_id, szolgaltatas_id),
  CONSTRAINT fk_csomag_szolg_csomag FOREIGN KEY (csomag_id)
    REFERENCES utazasi_csomagok(csomag_id) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_csomag_szolg_szolg FOREIGN KEY (szolgaltatas_id)
    REFERENCES szolgaltatasok(szolgaltatas_id) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 13. Konkret indulasi idopontok. Csomag_id NULL eseten egyeni utazasrol van szo.
CREATE TABLE utazasok (
  utazas_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  csomag_id BIGINT UNSIGNED NULL,
  egyeni_megnevezes VARCHAR(120) NULL,
  kiindulasi_uticel_id BIGINT UNSIGNED NOT NULL,
  cel_uticel_id BIGINT UNSIGNED NOT NULL,
  indulasi_datum DATE NOT NULL,
  visszaerkezesi_datum DATE NOT NULL,
  max_letszam SMALLINT UNSIGNED NOT NULL,
  egyeni_ar_fonkent DECIMAL(10,2) NULL,
  egyeni_penznem_id BIGINT UNSIGNED NULL,
  allapot ENUM('tervezett','foglalhato','betelt','torolt','lezarult') NOT NULL DEFAULT 'foglalhato',
  CHECK (visszaerkezesi_datum >= indulasi_datum),
  CHECK (max_letszam > 0),
  CHECK (egyeni_ar_fonkent IS NULL OR egyeni_ar_fonkent >= 0),
  CHECK (
    (csomag_id IS NOT NULL AND egyeni_megnevezes IS NULL AND egyeni_ar_fonkent IS NULL AND egyeni_penznem_id IS NULL)
    OR
    (csomag_id IS NULL AND egyeni_megnevezes IS NOT NULL AND egyeni_ar_fonkent IS NOT NULL AND egyeni_penznem_id IS NOT NULL)
  ),
  CONSTRAINT fk_utazas_csomag FOREIGN KEY (csomag_id)
    REFERENCES utazasi_csomagok(csomag_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_utazas_indul FOREIGN KEY (kiindulasi_uticel_id)
    REFERENCES uticelok(uticel_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_utazas_cel FOREIGN KEY (cel_uticel_id)
    REFERENCES uticelok(uticel_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_utazas_egyeni_penznem FOREIGN KEY (egyeni_penznem_id)
    REFERENCES penznemek(penznem_id) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 14. Egy konkret indulashoz rendelt kozlekedesi modok
CREATE TABLE utazas_kozlekedesi_modok (
  utazas_id BIGINT UNSIGNED NOT NULL,
  kozlekedesi_mod_id BIGINT UNSIGNED NOT NULL,
  megjegyzes VARCHAR(255) NULL,
  PRIMARY KEY (utazas_id, kozlekedesi_mod_id),
  CONSTRAINT fk_utazas_kozlekedes_utazas FOREIGN KEY (utazas_id)
    REFERENCES utazasok(utazas_id) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_utazas_kozlekedes_mod FOREIGN KEY (kozlekedesi_mod_id)
    REFERENCES kozlekedesi_modok(kozlekedesi_mod_id) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 15. Az adott utazashoz rendelt idegenvezetok es kiserok
CREATE TABLE utazas_munkatarsak (
  utazas_id BIGINT UNSIGNED NOT NULL,
  munkatars_id BIGINT UNSIGNED NOT NULL,
  feladat ENUM('idegenvezeto','kisero','szervezo') NOT NULL,
  megjegyzes VARCHAR(255) NULL,
  PRIMARY KEY (utazas_id, munkatars_id),
  CONSTRAINT fk_utazas_munkatars_utazas FOREIGN KEY (utazas_id)
    REFERENCES utazasok(utazas_id) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_utazas_munkatars_munkatars FOREIGN KEY (munkatars_id)
    REFERENCES munkatarsak(munkatars_id) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 16. Ugyfelek, akik foglalast adhatnak le
CREATE TABLE ugyfelek (
  ugyfel_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  vezeteknev VARCHAR(60) NOT NULL,
  keresztnev VARCHAR(60) NOT NULL,
  email VARCHAR(120) NOT NULL UNIQUE,
  telefon VARCHAR(30) NULL,
  lakcim VARCHAR(180) NULL,
  szuletesi_datum DATE NULL,
  regisztracio_datum DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  megjegyzes TEXT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 17. Foglalasok: az ugyfel egy konkret indulasi idopontra foglal
CREATE TABLE foglalasok (
  foglalas_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  ugyfel_id BIGINT UNSIGNED NOT NULL,
  utazas_id BIGINT UNSIGNED NOT NULL,
  foglalas_datum DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  allapot ENUM('ajanlat','fuggoben','megerositve','lemondva','teljesitve') NOT NULL DEFAULT 'fuggoben',
  vegosszeg DECIMAL(10,2) NOT NULL,
  penznem_id BIGINT UNSIGNED NOT NULL,
  megjegyzes TEXT NULL,
  CHECK (vegosszeg >= 0),
  CONSTRAINT fk_foglalas_ugyfel FOREIGN KEY (ugyfel_id)
    REFERENCES ugyfelek(ugyfel_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_foglalas_utazas FOREIGN KEY (utazas_id)
    REFERENCES utazasok(utazas_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_foglalas_penznem FOREIGN KEY (penznem_id)
    REFERENCES penznemek(penznem_id) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 18. Egy foglalashoz tobb utazo/resztvevo tartozhat
CREATE TABLE foglalas_resztvevok (
  resztvevo_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  foglalas_id BIGINT UNSIGNED NOT NULL,
  vezeteknev VARCHAR(60) NOT NULL,
  keresztnev VARCHAR(60) NOT NULL,
  szuletesi_datum DATE NULL,
  megjegyzes VARCHAR(255) NULL,
  CONSTRAINT fk_resztvevo_foglalas FOREIGN KEY (foglalas_id)
    REFERENCES foglalasok(foglalas_id) ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 19. A foglalas melle kert extra szolgaltatasok; az egysegar pillanatfelvetel
CREATE TABLE foglalas_szolgaltatasok (
  foglalas_id BIGINT UNSIGNED NOT NULL,
  szolgaltatas_id BIGINT UNSIGNED NOT NULL,
  mennyiseg SMALLINT UNSIGNED NOT NULL DEFAULT 1,
  egyseg_ar DECIMAL(10,2) NOT NULL,
  PRIMARY KEY (foglalas_id, szolgaltatas_id),
  CHECK (mennyiseg > 0),
  CHECK (egyseg_ar >= 0),
  CONSTRAINT fk_foglalas_szolg_foglalas FOREIGN KEY (foglalas_id)
    REFERENCES foglalasok(foglalas_id) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_foglalas_szolg_szolg FOREIGN KEY (szolgaltatas_id)
    REFERENCES szolgaltatasok(szolgaltatas_id) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 20. Befizetesek es visszateritesek
CREATE TABLE fizetesek (
  fizetes_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  foglalas_id BIGINT UNSIGNED NOT NULL,
  fizetes_datum DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  osszeg DECIMAL(10,2) NOT NULL,
  penznem_id BIGINT UNSIGNED NOT NULL,
  fizetesi_mod ENUM('keszpenz','banki_atutalas','kartya') NOT NULL,
  allapot ENUM('fuggoben','teljesult','sikertelen','visszateritett') NOT NULL DEFAULT 'fuggoben',
  tranzakcio_azonosito VARCHAR(80) NULL,
  CHECK (osszeg > 0),
  CONSTRAINT fk_fizetes_foglalas FOREIGN KEY (foglalas_id)
    REFERENCES foglalasok(foglalas_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_fizetes_penznem FOREIGN KEY (penznem_id)
    REFERENCES penznemek(penznem_id) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ================================================================
-- TESZTADATOK
-- A csomagnevek, napok es alaparak a vallalkozasi dokumentaciobol szarmaznak.
-- A tobbi rekord a mukodes kiprobalasahoz keszult szemlelteto adat.
-- ================================================================

INSERT INTO nemzetek (nemzet_id, nev, leiras) VALUES
(1, 'Föld Királysága', 'Hatalmas, valtozatos terulet nagyvarosokkal, hegyvidekkel es sivataggal.'),
(2, 'Tűz Népe', 'Szigetekbol allo terulet, fejlett hajozasi kulturaval.'),
(3, 'Víz Törzsei', 'Eszaki es deli, eltero sarkvideki kozossegek.'),
(4, 'Légi Nomádok', 'A negy legtemplomhoz es a nomadok oroksegehez kapcsolodo helyszinek.');

INSERT INTO regiok (regio_id, nemzet_id, nev, leiras) VALUES
(1, 1, 'Föld Királysága', 'Varosok, hegyvidekek, erdok es a Si Wong-sivatag.'),
(2, 2, 'Tűz-szigetek', 'Vulkanikus tajak, tengerpartok es hajozasi kozpontok.'),
(3, 3, 'Északi Víz Törzse', 'Jegvideki latvanyossagok es kulonleges varoskep.'),
(4, 3, 'Déli Víz Törzse', 'Kisebb kozossegek es halaszati hagyomanyok.'),
(5, 4, 'Légi Nomádok öröksége', 'A negy legtemplom es a nomad kulturahoz kotodo helyszinek.');

INSERT INTO uticelok (uticel_id, regio_id, nev, ismertetes, nehezsegi_szint) VALUES
(1, 1, 'Ba Sing Se', 'Politikai es kulturalis kozpont, piacokkal, teahazakkal es tortenelmi helyszinekkel.', 'konnyu'),
(2, 1, 'Omashu', 'Hegyek koze epult varos, kulonleges kozlekedesi rendszerrel.', 'konnyu'),
(3, 1, 'Si Wong-sivatag', 'Sivatagi expediciok celpontja; megfelelo felszereles es kiseret szukseges.', 'nehez'),
(4, 2, 'Tűz-szigetek', 'Vulkanikus tajak, tengerpartok es varosnezo programok.', 'kozepes'),
(5, 3, 'Északi Víz Törzse', 'Jegvideki taj es kulturális programok.', 'kozepes'),
(6, 4, 'Déli Víz Törzse', 'Sarkvideki tajak es halaszati hagyomanyok.', 'kozepes'),
(7, 5, 'A négy légtemplom', 'A Legi Nomadok oroksegehez tartozo, tisztelettel latogathato helyszinek.', 'kozepes');

INSERT INTO utazasi_kategoriak (kategoria_id, nev, jellemzes, elony, hatrany) VALUES
(1, 'Helyi', 'Rovid, egy napos utak.', 'Olcso es konnyen szervezheto.', 'Korlatozott tavolsag.'),
(2, 'Kulturális', 'Varosok es tortenelmi helyszinek felkeresese.', 'Tanulsagos es valtozatos.', 'Tobb szervezest igenyel.'),
(3, 'Expedíció', 'Tavoli, tobbnapos utak.', 'Kulonleges elmeny.', 'Dragabb, idojarasfuggo.'),
(4, 'Prémium', 'Kulonleges kozlekedes, peldaul repulo boleny.', 'Gyors es exkluziv.', 'Nagyon korlatozott kapacitas.');

INSERT INTO kozlekedesi_modok (kozlekedesi_mod_id, nev, tipus, leiras, korlatozott_kapacitas) VALUES
(1, 'Karaván', 'foldi', 'Szárazföldi utazas karavannal.', 0),
(2, 'Helyi szárazföldi közlekedés', 'foldi', 'Szekerek, allati vontatasu jarmuvek, lovak es helyi megoldasok.', 0),
(3, 'Hajó', 'vizi', 'Folyami vagy tengeri hajozas.', 0),
(4, 'Repülő bölény', 'legi', 'Ritka, elore foglalhato, korlatozott kapacitasu utazasi mod.', 1),
(5, 'Tűz Népe légi járművei', 'legi', 'A Tuz Nepe fejlettebb legi jarmuvei.', 1),
(6, 'Gyalogos útvonal', 'foldi', 'Gyalogosan teljesitett utvonal.', 0);

INSERT INTO penznemek (penznem_id, kod, nev, valtas_rezben) VALUES
(1, 'REZ', 'Réz', 1.00),
(2, 'EZU', 'Ezüst', 100.00),
(3, 'ARA', 'Arany', 10000.00);

INSERT INTO munkatarsak (munkatars_id, vezeteknev, keresztnev, beosztas, email, telefon, aktiv) VALUES
(1, 'Sato', 'Ren', 'Idegenvezető', 'ren.sato@example.test', '+100-555-0101', 1),
(2, 'Tala', 'Mira', 'Expedíciós kísérő', 'mira.tala@example.test', '+100-555-0102', 1),
(3, 'Jin', 'Kato', 'Utazásszervező', 'jin.kato@example.test', '+100-555-0103', 1);

INSERT INTO utazasi_csomagok (csomag_id, kategoria_id, nev, leiras, idotartam_nap, ar_fonkent, penznem_id, max_letszam, aktiv) VALUES
(1, 1, 'Omashu Express', 'Egynapos varosnezes es kulonleges kozlekedesi elmeny Omashuban.', 1, 8.00, 3, 20, 1),
(2, 2, 'Ba Sing Se – Kultúra', 'Negynapos varosnezes, piacok, teahazak es kulturális programok.', 4, 32.00, 3, 16, 1),
(3, 2, 'Tűz-szigetek', 'Hathnapos tengerparti es kulturális utazas a Tuz-szigeteken.', 6, 48.00, 3, 24, 1),
(4, 3, 'Északi jégexpedíció', 'Hetnapos jegvideki expedicio hajoval es helyi kozlekedessel.', 7, 60.00, 3, 14, 1),
(5, 3, 'Négy Nemzet Körút', 'Tizennegy napos, tobb nemzetet es regiot erinto korut.', 14, 120.00, 3, 20, 1),
(6, 4, 'Bölényes prémium út', 'Haromnapos kulonleges panoramaut repulo bolennyel.', 3, 180.00, 3, 4, 1);

INSERT INTO csomag_uticelok (csomag_id, sorrend, uticel_id, szerep, megjegyzes) VALUES
(1, 1, 2, 'celallomas', 'Omashu jellegzetes kozlekedesi rendszere.'),
(2, 1, 1, 'celallomas', 'Varosnezes, piacok es teahazak.'),
(3, 1, 4, 'celallomas', 'Tengerparti es kulturális programok.'),
(4, 1, 5, 'celallomas', 'Jegvideki kulturális program.'),
(5, 1, 1, 'kiindulopont', 'A korut szemlelteto kiindulopontja.'),
(5, 2, 2, 'koztes_allomas', 'Feldi kiralysagbeli varos.'),
(5, 3, 4, 'koztes_allomas', 'Tuz-szigeteki allomas.'),
(5, 4, 5, 'celallomas', 'Eszaki vizvideki allomas.'),
(6, 1, 7, 'celallomas', 'Kis letszamu, elore foglalhato latogatas.');

INSERT INTO csomag_kozlekedesi_modok (csomag_id, kozlekedesi_mod_id, megjegyzes) VALUES
(1, 2, 'Helyi szarazfoldi kozlekedes.'),
(2, 1, 'Karavanos utazas.'),
(2, 2, 'Varoson beluli kozlekedes.'),
(3, 3, 'Tengeri hajozas.'),
(4, 3, 'Hajout az eszaki teruletek fele.'),
(4, 2, 'Helyi kozlekedes az erkezes utan.'),
(5, 3, 'Hajout a nemzetek kozott.'),
(5, 1, 'Szárazföldi karavanszakasz.'),
(6, 4, 'Korlatozott kapacitasu repulo boleny.'),
(6, 2, 'Helyi kozlekedes az indulasi es erkezesi pontokon.');

INSERT INTO szolgaltatasok (szolgaltatas_id, nev, tipus, leiras, ar, penznem_id, ar_egyseg, aktiv) VALUES
(1, 'Helyi idegenvezetés', 'idegenvezeto', 'Helyi idegenvezeto altal vezetett program.', 4.00, 3, 'fő', 1),
(2, 'Szállás Ba Sing Se-ben', 'szallas', 'Ejszakankenti szallashelyi szolgaltatas.', 3.00, 3, 'éjszaka', 1),
(3, 'Extra étkezés', 'etkezes', 'A csomag alapajan felul kerheto etkezes.', 2.00, 3, 'fő', 1),
(4, 'Expedíciós felszerelés', 'felszereles', 'A nehezebb expediciokhoz szukseges felszereles.', 6.00, 3, 'fő', 1),
(5, 'Expedíciós kísérő', 'kiseret', 'Tapasztalt kísérő hosszabb vagy nehezebb utakhoz.', 8.00, 3, 'fő', 1),
(6, 'Repülő bölényes panorámaút', 'program', 'A Bölényes prémium út részeként biztosított panorámaprogram.', 0.00, 3, 'alkalom', 1);

INSERT INTO csomag_szolgaltatasok (csomag_id, szolgaltatas_id, benne_van_az_arban, valaszthato, megjegyzes) VALUES
(1, 1, 1, 0, 'A varosnezes az alapcsomag resze.'),
(2, 1, 1, 0, 'A vezetett kulturális program az alapcsomag resze.'),
(2, 2, 0, 1, 'A szallas kulon is kivalaszthato.'),
(3, 1, 0, 1, 'Opcionális helyi idegenvezetes.'),
(3, 3, 0, 1, 'Opcionális extra etkezes.'),
(4, 5, 1, 0, 'Az expedicios kiseret az alapcsomag resze.'),
(4, 4, 0, 1, 'Opcionális felszereles.'),
(6, 6, 1, 0, 'A panoramaut az alapcsomag resze; a bolenyek kapacitasa korlatozott.');

INSERT INTO utazasok (utazas_id, csomag_id, egyeni_megnevezes, kiindulasi_uticel_id, cel_uticel_id, indulasi_datum, visszaerkezesi_datum, max_letszam, egyeni_ar_fonkent, egyeni_penznem_id, allapot) VALUES
(1, 1, NULL, 1, 2, '2026-12-05', '2026-12-05', 20, NULL, NULL, 'foglalhato'),
(2, 2, NULL, 1, 1, '2026-12-10', '2026-12-14', 16, NULL, NULL, 'foglalhato'),
(3, 3, NULL, 1, 4, '2026-12-15', '2026-12-21', 24, NULL, NULL, 'foglalhato'),
(4, 4, NULL, 1, 5, '2026-12-20', '2026-12-27', 14, NULL, NULL, 'foglalhato'),
(5, 5, NULL, 1, 1, '2027-01-05', '2027-01-19', 20, NULL, NULL, 'foglalhato'),
(6, 6, NULL, 1, 7, '2026-12-08', '2026-12-11', 4, NULL, NULL, 'foglalhato'),
(7, NULL, 'Egyéni sivatagi expedíció', 2, 3, '2026-12-12', '2026-12-15', 6, 75.00, 3, 'foglalhato');

INSERT INTO utazas_kozlekedesi_modok (utazas_id, kozlekedesi_mod_id, megjegyzes) VALUES
(1, 2, 'Helyi szarazfoldi ut.'),
(2, 1, 'Karavan, majd helyi kozlekedes.'),
(2, 2, 'Varoson beluli kozlekedes.'),
(3, 3, 'Hajout a Tuz-szigetekre.'),
(4, 3, 'Hajout az Eszaki Viz Torzsehez.'),
(4, 2, 'Helyi kozlekedes.'),
(5, 3, 'Hajout a korut tengeri szakaszan.'),
(5, 1, 'Karavanos szarazfoldi szakasz.'),
(6, 4, 'Repulo boleny; legfeljebb 4 utas.'),
(7, 1, 'Karavanos megkozelites.'),
(7, 6, 'Gyalogos sivatagi szakasz.');

INSERT INTO utazas_munkatarsak (utazas_id, munkatars_id, feladat, megjegyzes) VALUES
(2, 1, 'idegenvezeto', 'Varosnezo programok vezetese.'),
(3, 1, 'idegenvezeto', 'Kulturalis programok vezetese.'),
(4, 2, 'kisero', 'Expedicios kiseret.'),
(5, 1, 'idegenvezeto', 'A korut kulturalis programjai.'),
(6, 2, 'kisero', 'A kulonleges ut biztonsagi kiserete.'),
(7, 2, 'kisero', 'Sivatagi kiseret es biztonsagi felugyelet.');

INSERT INTO ugyfelek (ugyfel_id, vezeteknev, keresztnev, email, telefon, lakcim, szuletesi_datum, regisztracio_datum, megjegyzes) VALUES
(1, 'Sen', 'Mira', 'mira.sen@example.test', '+100-555-0201', 'Ba Sing Se, also negyed', '1995-04-12', '2026-11-01 10:00:00', 'Tesztugyfel.'),
(2, 'Wei', 'Jin', 'jin.wei@example.test', '+100-555-0202', 'Omashu, fo ter', '1990-08-03', '2026-11-03 11:30:00', NULL),
(3, 'Kaya', 'Nori', 'nori.kaya@example.test', '+100-555-0203', 'Eszaki Viz Torzse', '2001-02-21', '2026-11-05 09:15:00', 'Tesztugyfel.'),
(4, 'Rin', 'Tao', 'tao.rin@example.test', '+100-555-0204', 'Omashu, keleti kapu', '1988-12-11', '2026-11-10 14:45:00', 'Egyeni ut irant erdeklodik.');

INSERT INTO foglalasok (foglalas_id, ugyfel_id, utazas_id, foglalas_datum, allapot, vegosszeg, penznem_id, megjegyzes) VALUES
(1, 1, 1, '2026-11-12 10:00:00', 'megerositve', 16.00, 3, 'Ket resztvevo, teljes osszeg befizetve.'),
(2, 2, 3, '2026-11-18 12:30:00', 'fuggoben', 104.00, 3, 'Ket resztvevo; extra idegenvezetes igenyelve.'),
(3, 3, 6, '2026-11-19 08:20:00', 'megerositve', 180.00, 3, 'Egy fo; premium hely foglalva.'),
(4, 4, 7, '2026-11-25 15:10:00', 'fuggoben', 154.00, 3, 'Ket resztvevo; egyeni ut es extra etkezes.');

INSERT INTO foglalas_resztvevok (resztvevo_id, foglalas_id, vezeteknev, keresztnev, szuletesi_datum, megjegyzes) VALUES
(1, 1, 'Sen', 'Mira', '1995-04-12', NULL),
(2, 1, 'Sen', 'Aki', '1997-06-20', NULL),
(3, 2, 'Wei', 'Jin', '1990-08-03', NULL),
(4, 2, 'Wei', 'Lan', '1992-01-17', NULL),
(5, 3, 'Kaya', 'Nori', '2001-02-21', NULL),
(6, 4, 'Rin', 'Tao', '1988-12-11', NULL),
(7, 4, 'Rin', 'Mei', '1991-09-09', NULL);

INSERT INTO foglalas_szolgaltatasok (foglalas_id, szolgaltatas_id, mennyiseg, egyseg_ar) VALUES
(2, 1, 2, 4.00),
(4, 3, 2, 2.00);

INSERT INTO fizetesek (fizetes_id, foglalas_id, fizetes_datum, osszeg, penznem_id, fizetesi_mod, allapot, tranzakcio_azonosito) VALUES
(1, 1, '2026-11-12 10:05:00', 16.00, 3, 'keszpenz', 'teljesult', 'TESZT-FOG-0001'),
(2, 2, '2026-11-18 12:45:00', 50.00, 3, 'banki_atutalas', 'teljesult', 'TESZT-FOG-0002'),
(3, 3, '2026-11-19 08:25:00', 180.00, 3, 'kartya', 'teljesult', 'TESZT-FOG-0003'),
(4, 4, '2026-11-25 15:20:00', 80.00, 3, 'banki_atutalas', 'teljesult', 'TESZT-FOG-0004');

-- Hasznos ellenorzo lekerdezes: szabad ferohelyek az egyes indulasi idopontoknal.
-- A fuggoben es megerositett foglalasokban szereplo utasokat is beleszamitja.
-- SELECT u.utazas_id,
--        COALESCE(c.nev, u.egyeni_megnevezes) AS utazas_neve,
--        u.max_letszam,
--        u.max_letszam - COALESCE(SUM(CASE WHEN f.allapot IN ('fuggoben','megerositve')
--          THEN (SELECT COUNT(*) FROM foglalas_resztvevok fr WHERE fr.foglalas_id=f.foglalas_id)
--          ELSE 0 END), 0) AS szabad_hely
-- FROM utazasok u
-- LEFT JOIN utazasi_csomagok c ON c.csomag_id=u.csomag_id
-- LEFT JOIN foglalasok f ON f.utazas_id=u.utazas_id
-- GROUP BY u.utazas_id, c.nev, u.egyeni_megnevezes, u.max_letszam;

-- Az SQL-azonositok ekezet nelkuliek, a megjelenitett adatok magyar nyelvuek.
