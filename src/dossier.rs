//! Embedded real scientific dossier fetched via RCSB PDB, PubChem, and arXiv plugins.
use serde::Deserialize;
use std::collections::HashMap;
use std::sync::OnceLock;

#[derive(Debug, Clone, Deserialize)]
pub struct PdbStruct { pub title: String }
#[derive(Debug, Clone, Deserialize)]
pub struct PdbExptl { pub method: String }
#[derive(Debug, Clone, Deserialize)]
pub struct PdbEntryInfo {
    pub resolution_combined: Option<Vec<f32>>,
    pub deposited_atom_count: Option<u32>,
    pub molecular_weight: Option<f32>,
}
#[derive(Debug, Clone, Deserialize)]
pub struct PdbCitation {
    pub title: Option<String>,
    pub year: Option<i32>,
    pub rcsb_journal_abbrev: Option<String>,
}
#[derive(Debug, Clone, Deserialize)]
pub struct PdbEntry {
    pub rcsb_id: String,
    #[serde(rename = "struct")]
    pub struct_info: PdbStruct,
    pub exptl: Vec<PdbExptl>,
    pub rcsb_entry_info: PdbEntryInfo,
    pub rcsb_primary_citation: Option<PdbCitation>,
}

#[derive(Debug, Clone, Deserialize)]
pub struct PubChemProp {
    #[serde(rename = "CID")]
    pub cid: u64,
    #[serde(rename = "Title")]
    pub title: Option<String>,
    #[serde(rename = "MolecularFormula")]
    pub formula: Option<String>,
    #[serde(rename = "MolecularWeight")]
    pub mw: Option<String>,
    #[serde(rename = "XLogP")]
    pub xlogp: Option<f32>,
    #[serde(rename = "TPSA")]
    pub tpsa: Option<f32>,
    #[serde(rename = "HBondDonorCount")]
    pub hbd: Option<u32>,
    #[serde(rename = "HBondAcceptorCount")]
    pub hba: Option<u32>,
}

#[derive(Debug, Clone, Deserialize)]
pub struct ArxivPaper {
    pub id: String,
    pub title: String,
    pub published: String,
    pub authors: Vec<String>,
    pub pdf_url: Option<String>,
}

#[derive(Debug, Clone, Deserialize, Default)]
pub struct ScienceDossier {
    #[serde(default)]
    pub pdb: Vec<PdbEntry>,
    #[serde(default)]
    pub pubchem: Vec<PubChemProp>,
    #[serde(default)]
    pub arxiv: HashMap<String, Vec<ArxivPaper>>,
}

const DOSSIER_JSON: &str = include_str!("../data/science_dossier.json");

pub fn get() -> &'static ScienceDossier {
    static CACHE: OnceLock<ScienceDossier> = OnceLock::new();
    CACHE.get_or_init(|| serde_json::from_str(DOSSIER_JSON).unwrap_or_default())
}
