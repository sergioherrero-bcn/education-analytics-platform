# Mòdul ORM amb models SQLAlchemy per a les taules principals de l'aplicació.
# Defineix les entitats i les restriccions d'integritat (Unique, Check, ForeignKey).
# Aquest fitxer s'usa per crear l'esquema i com a referència de tipus per a les insercions.

from sqlalchemy import (
    create_engine, Column, Integer, String, Date, Time, Boolean,
    DECIMAL, ForeignKey, UniqueConstraint, CheckConstraint
)
from sqlalchemy.orm import declarative_base, relationship

# Base declarativa que utilitzaran tots els models
Base = declarative_base()

# Representa un curs escolar (ex. "1r ESO"). Conté noms i anys d'inici/fi.
class Curs(Base):
    __tablename__ = 'CURSOS'
    id_curs = Column(Integer, primary_key=True)
    nom_curs = Column(String(50), nullable=False)
    any_inici = Column(Integer, nullable=False)
    any_final = Column(Integer, nullable=False)
    __table_args__ = (CheckConstraint('any_inici < any_final', name='chk_cursos_anys'),)

# Representa un grup/classe d'un curs i any acadèmic. Nom del grup únic per any.
class Grup(Base):
    __tablename__ = 'GRUPS'
    id_grup = Column(Integer, primary_key=True)
    id_curs = Column(Integer, ForeignKey('CURSOS.id_curs'), nullable=False)
    nom_grup = Column(String(50), nullable=False)
    any_academic = Column(String(10), nullable=False)
    curs = relationship("Curs")
    __table_args__ = (UniqueConstraint('nom_grup', 'any_academic', name='uq_grups_nom_any'),)

# Representa un alumne assignat a un grup; inclou dades personals i nivell.
# El camp 'genere' està restringit pel CheckConstraint.
class Alumne(Base):
    __tablename__ = 'ALUMNES'
    id_alumne = Column(Integer, primary_key=True)
    id_grup = Column(Integer, ForeignKey('GRUPS.id_grup'), nullable=False)
    nom = Column(String(100), nullable=False)
    cognom = Column(String(100), nullable=False)
    data_naixement = Column(Date, nullable=False)
    genere = Column(String(10), nullable=False)
    nivell_educatiu = Column(String(50))
    curs = Column(String(20), nullable=False)
    any_academic = Column(String(10), nullable=False)
    grup = relationship("Grup")
    __table_args__ = (CheckConstraint("genere IN ('M', 'F', 'Altres')", name='chk_alumnes_genere'),)

# Representa una assignatura amb el seu nom i àrea de coneixement.
class Assignatura(Base):
    __tablename__ = 'ASSIGNATURES'
    id_assignatura = Column(Integer, primary_key=True)
    nom_assignatura = Column(String(100), nullable=False, unique=True)
    area_coneixement = Column(String(50))

# Representa un professor amb nom, cognoms i especialitat.
class Professor(Base):
    __tablename__ = 'PROFESSORS'
    id_professor = Column(Integer, primary_key=True)
    nom_professor = Column(String(100), nullable=False)
    cognom_professor = Column(String(100), nullable=False)
    especialitat = Column(String(100))

# Representa una nota atribuïda a un alumne per una assignatura i trimestre.
# Conté restriccions d'unicitat, rang de trimestre i rang de nota (0.00-10.00).
class Nota(Base):
    __tablename__ = 'NOTES'
    id_nota = Column(Integer, primary_key=True)
    id_alumne = Column(Integer, ForeignKey('ALUMNES.id_alumne', ondelete='CASCADE'), nullable=False)
    id_assignatura = Column(Integer, ForeignKey('ASSIGNATURES.id_assignatura'), nullable=False)
    id_professor = Column(Integer, ForeignKey('PROFESSORS.id_professor', ondelete='SET NULL'))
    trimestre = Column(Integer, nullable=False)
    nota = Column(DECIMAL(4, 2), nullable=False)
    data_avaluacio = Column(Date, nullable=False)
    alumne = relationship("Alumne")
    assignatura = relationship("Assignatura")
    professor = relationship("Professor")
    __table_args__ = (
        UniqueConstraint('id_alumne', 'id_assignatura', 'trimestre', name='uq_notes_alumne_assignatura_trimestre'),
        CheckConstraint('trimestre BETWEEN 1 AND 3', name='chk_notes_trimestre'),
        CheckConstraint('nota BETWEEN 0.00 AND 10.00', name='chk_notes_nota'),
    )

# Registre d'assistència per alumne/assignatura/data/hora.
# UniqueConstraint evita duplicats exactes per sessió.
class Assistencia(Base):
    __tablename__ = 'ASSISTENCIA'
    id_assistencia = Column(Integer, primary_key=True)
    id_alumne = Column(Integer, ForeignKey('ALUMNES.id_alumne', ondelete='CASCADE'), nullable=False)
    id_assignatura = Column(Integer, ForeignKey('ASSIGNATURES.id_assignatura'), nullable=False)
    data_classe = Column(Date, nullable=False)
    hora_inici = Column(Time, nullable=False)
    hora_final = Column(Time, nullable=False)
    present = Column(Boolean, nullable=False)
    causa_absencia = Column(String(200))
    alumne = relationship("Alumne")
    assignatura = relationship("Assignatura")
    __table_args__ = (UniqueConstraint('id_alumne', 'id_assignatura', 'data_classe', 'hora_inici', name='uq_assistencia_registre'),)

# Resultats de proves de competències per alumne i any acadèmic.
# Únic per alumne+any_academic.
class ProvaCompetencies(Base):
    __tablename__ = 'PROVES_COMPETENCIES'
    id_prova = Column(Integer, primary_key=True)
    id_alumne = Column(Integer, ForeignKey('ALUMNES.id_alumne', ondelete='CASCADE'), nullable=False)
    any_academic = Column(String(10), nullable=False)
    cat_linguistica = Column(DECIMAL(4, 2), nullable=False)
    cas_linguistica = Column(DECIMAL(4, 2), nullable=False)
    estr_linguistica = Column(DECIMAL(4, 2), nullable=False)
    matematica = Column(DECIMAL(4, 2), nullable=False)
    cientifica = Column(DECIMAL(4, 2), nullable=False)
    alumne = relationship("Alumne")
    __table_args__ = (UniqueConstraint('id_alumne', 'any_academic', name='uq_proves_competencies_alumne_any'),)

# Taula d'estadístiques agregades. Emmagatzema mitjana, desviació i nombre d'alumnes
# per combinacions d'agrupació (any_academic, nom_competencia, genere, tipus_centre, servei_territorial).
class EstadistiquesAgregades(Base):
    __tablename__ = 'ESTADISTIQUES_AGREGADES_COMPETENCIES'
    id_estadistica = Column(Integer, primary_key=True, autoincrement=True)
    any_academic = Column(String(10), nullable=False)
    nom_competencia = Column(String(50), nullable=False)
    genere = Column(String(10), nullable=True)
    tipus_centre = Column(String(50), nullable=True)
    servei_territorial = Column(String(100), nullable=True)
    mitjana_puntuacio = Column(DECIMAL(5, 2), nullable=False)
    desviacio_estandard = Column(DECIMAL(5, 2), nullable=False)
    nombre_alumnes = Column(Integer, nullable=False)
    __table_args__ = (UniqueConstraint('any_academic', 'nom_competencia', 'genere', 'tipus_centre', 'servei_territorial', name='uq_estadistiques_grups'),)