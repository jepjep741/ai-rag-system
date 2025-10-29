#!/usr/bin/env python3
"""
Dokumenttien käsittelyskripti RAG-järjestelmälle
Prosessoi ja valmistelee dokumentit vektorointia varten
"""

import os
import sys
import json
import argparse
from pathlib import Path
from typing import List, Dict, Any
import mimetypes

# Tuetut tiedostomuodot
SUPPORTED_FORMATS = {
    '.txt': 'text',
    '.md': 'markdown',
    '.pdf': 'pdf',
    '.doc': 'word',
    '.docx': 'word',
    '.html': 'html',
    '.htm': 'html',
    '.json': 'json',
    '.csv': 'csv',
    '.py': 'python',
    '.js': 'javascript',
    '.java': 'java',
    '.cpp': 'cpp',
    '.c': 'c',
    '.rs': 'rust',
    '.go': 'go'
}

class DocumentProcessor:
    def __init__(self, documents_dir: str = "./documents"):
        self.documents_dir = Path(documents_dir)
        self.documents_dir.mkdir(exist_ok=True)

    def scan_documents(self) -> List[Dict[str, Any]]:
        """Skannaa documents-kansion ja listaa kaikki dokumentit"""
        documents = []

        for file_path in self.documents_dir.rglob("*"):
            if file_path.is_file():
                ext = file_path.suffix.lower()
                if ext in SUPPORTED_FORMATS:
                    doc_info = {
                        "name": file_path.name,
                        "path": str(file_path),
                        "size": file_path.stat().st_size,
                        "type": SUPPORTED_FORMATS[ext],
                        "extension": ext
                    }
                    documents.append(doc_info)

        return documents

    def organize_documents(self):
        """Järjestä dokumentit tyypin mukaan alikansioihin"""
        for file_path in self.documents_dir.glob("*"):
            if file_path.is_file():
                ext = file_path.suffix.lower()
                if ext in SUPPORTED_FORMATS:
                    doc_type = SUPPORTED_FORMATS[ext]
                    type_dir = self.documents_dir / doc_type
                    type_dir.mkdir(exist_ok=True)

                    new_path = type_dir / file_path.name
                    if not new_path.exists():
                        file_path.rename(new_path)
                        print(f"Siirretty: {file_path.name} -> {doc_type}/")

    def create_metadata(self, documents: List[Dict[str, Any]]):
        """Luo metadata.json tiedosto dokumenteista"""
        metadata = {
            "total_documents": len(documents),
            "document_types": {},
            "documents": documents
        }

        # Laske dokumenttityypit
        for doc in documents:
            doc_type = doc["type"]
            if doc_type not in metadata["document_types"]:
                metadata["document_types"][doc_type] = 0
            metadata["document_types"][doc_type] += 1

        # Tallenna metadata
        metadata_path = self.documents_dir / "metadata.json"
        with open(metadata_path, "w", encoding="utf-8") as f:
            json.dump(metadata, f, indent=2, ensure_ascii=False)

        print(f"Metadata tallennettu: {metadata_path}")

    def validate_documents(self) -> Dict[str, List[str]]:
        """Tarkista dokumenttien kelpoisuus"""
        results = {
            "valid": [],
            "invalid": [],
            "warnings": []
        }

        for file_path in self.documents_dir.rglob("*"):
            if file_path.is_file():
                # Tarkista tiedostokoko
                size_mb = file_path.stat().st_size / (1024 * 1024)

                if size_mb > 100:
                    results["warnings"].append(
                        f"{file_path.name}: Suuri tiedosto ({size_mb:.2f} MB)"
                    )

                # Tarkista tuettu formaatti
                ext = file_path.suffix.lower()
                if ext in SUPPORTED_FORMATS:
                    results["valid"].append(file_path.name)
                else:
                    results["invalid"].append(
                        f"{file_path.name}: Ei-tuettu formaatti {ext}"
                    )

        return results

    def prepare_for_rag(self):
        """Valmistele dokumentit RAG-käsittelyä varten"""
        print("Valmistellaan dokumentteja RAG-käsittelyä varten...")

        # Skannaa dokumentit
        documents = self.scan_documents()

        if not documents:
            print("Ei dokumentteja käsiteltäväksi!")
            return

        print(f"Löydetty {len(documents)} dokumenttia")

        # Näytä tilastot
        print("\nDokumenttityypit:")
        type_counts = {}
        for doc in documents:
            doc_type = doc["type"]
            type_counts[doc_type] = type_counts.get(doc_type, 0) + 1

        for doc_type, count in sorted(type_counts.items()):
            print(f"  - {doc_type}: {count} tiedostoa")

        # Luo metadata
        self.create_metadata(documents)

        # Validoi dokumentit
        validation = self.validate_documents()

        if validation["invalid"]:
            print("\nEi-tuetut tiedostot:")
            for msg in validation["invalid"]:
                print(f"  ❌ {msg}")

        if validation["warnings"]:
            print("\nVaroitukset:")
            for msg in validation["warnings"]:
                print(f"  ⚠️ {msg}")

        print(f"\n✅ {len(validation['valid'])} dokumenttia valmiina RAG-käsittelyyn")

def main():
    parser = argparse.ArgumentParser(
        description="Dokumenttien käsittely RAG-järjestelmälle"
    )

    parser.add_argument(
        "--scan",
        action="store_true",
        help="Skannaa ja listaa dokumentit"
    )

    parser.add_argument(
        "--organize",
        action="store_true",
        help="Järjestä dokumentit tyypin mukaan"
    )

    parser.add_argument(
        "--validate",
        action="store_true",
        help="Validoi dokumentit"
    )

    parser.add_argument(
        "--prepare",
        action="store_true",
        help="Valmistele kaikki dokumentit RAG-käsittelyä varten"
    )

    parser.add_argument(
        "--dir",
        type=str,
        default="./documents",
        help="Dokumenttikansio (oletus: ./documents)"
    )

    args = parser.parse_args()

    processor = DocumentProcessor(args.dir)

    if args.scan:
        documents = processor.scan_documents()
        print(f"Löydetty {len(documents)} dokumenttia:")
        for doc in documents:
            size_kb = doc["size"] / 1024
            print(f"  - {doc['name']} ({size_kb:.2f} KB, {doc['type']})")

    elif args.organize:
        processor.organize_documents()
        print("Dokumentit järjestetty!")

    elif args.validate:
        results = processor.validate_documents()
        print(f"Kelvolliset: {len(results['valid'])}")
        print(f"Virheelliset: {len(results['invalid'])}")
        print(f"Varoitukset: {len(results['warnings'])}")

        if results["invalid"]:
            print("\nVirheelliset:")
            for msg in results["invalid"]:
                print(f"  - {msg}")

    elif args.prepare:
        processor.prepare_for_rag()

    else:
        # Oletustoiminto
        processor.prepare_for_rag()

if __name__ == "__main__":
    main()