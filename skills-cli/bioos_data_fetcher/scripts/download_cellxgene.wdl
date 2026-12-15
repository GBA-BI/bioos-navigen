version 1.0

task CensusFetchByFilters {
 input {
  Array[String] dataset_id = []
  Array[String] tissue_general = []
  Array[String] disease = []
  Array[String] cell_type = []
  String census_version = "2025-11-08"
  String organism = "Homo sapiens"
  Boolean primary_only = true
  Int preview_per_label = 0
  Int max_cells = 200000
  String docker_image = "registry-vpc.miracle.ac.cn/auto-build/bioevidence-census-scanpy:20261112-fixed-tools-v2"
  Int cpu_threads = 4
  Int memory_gb = 16
  Int disk_space_gb = 100
  Int timeout_seconds = 1200
 }
 File fields = write_json(object {
  dataset_id: dataset_id,
  tissue_general: tissue_general,
  disease: disease,
  cell_type: cell_type,
  census_version: census_version,
  organism: organism,
  primary_only: primary_only
 })
 command <<<
  set -euo pipefail
  export PYTHONUNBUFFERED=1 OMP_NUM_THREADS=~{cpu_threads} OPENBLAS_NUM_THREADS=~{cpu_threads}
  /opt/bioevidence/bin/python /opt/bioevidence/tools/build_census_query.py --fields "~{fields}" --output resolved-query.json
  timeout ~{timeout_seconds} /opt/bioevidence/bin/python /opt/bioevidence/tools/census_fetch.py \
   --query resolved-query.json --output-dir out --max-cells ~{max_cells} \
   --preview-per-label ~{preview_per_label} 2>&1 | tee download.log
 >>>
 output {
  File resolved_query = "resolved-query.json"
  File raw_counts_h5ad = "out/raw-counts.h5ad"
  File query_metadata = "out/query-metadata.json"
  File dataset_manifest = "out/dataset-manifest.csv"
  File preflight = "out/preflight.json"
  File log = "download.log"
 }
 runtime {
  docker: docker_image
  memory: memory_gb + "GB"
  disk_space: disk_space_gb + "GB"
  cpu: cpu_threads
 }
}

workflow CellxgeneDownloadByFilters {
 input {
  Array[String] dataset_id = []
  Array[String] tissue_general = []
  Array[String] disease = []
  Array[String] cell_type = []
  String census_version = "2025-11-08"
  String organism = "Homo sapiens"
  Boolean primary_only = true
  Int preview_per_label = 0
  Int max_cells = 200000
 }
 call CensusFetchByFilters {
  input:
   dataset_id=dataset_id, tissue_general=tissue_general, disease=disease, cell_type=cell_type,
   census_version=census_version, organism=organism, primary_only=primary_only,
   preview_per_label=preview_per_label, max_cells=max_cells
 }
 output {
  File resolved_query=CensusFetchByFilters.resolved_query
  File raw_counts_h5ad=CensusFetchByFilters.raw_counts_h5ad
  File query_metadata=CensusFetchByFilters.query_metadata
  File dataset_manifest=CensusFetchByFilters.dataset_manifest
  File preflight=CensusFetchByFilters.preflight
  File log=CensusFetchByFilters.log
 }
}
