version 1.0

task Differential {
 input {
  String author_sha256
  File raw_counts_h5ad
  String groupby
  String case_group
  String control_group
  String docker_image
  Int top_k = 100
  Int cpu_threads = 4
  Int memory_gb = 32
  Int disk_space_gb = 100
  Int timeout_seconds = 1800
 }
 command <<<
  set -euo pipefail
  export PYTHONUNBUFFERED=1 OMP_NUM_THREADS=~{cpu_threads} OPENBLAS_NUM_THREADS=~{cpu_threads} NUMBA_DISABLE_JIT=1
  timeout ~{timeout_seconds} /opt/bioevidence/bin/python /opt/bioevidence/tools/offline_differential.py \
   --input-h5ad "~{raw_counts_h5ad}" --author-script /opt/bioevidence/tools/author_cellxgene_differential.py \
   --author-sha256 "~{author_sha256}" \
   --groupby='~{sub(groupby, "'", "'\"'\"'")}' \
   --case-group='~{sub(case_group, "'", "'\"'\"'")}' \
   --control-group='~{sub(control_group, "'", "'\"'\"'")}' \
   --top-k ~{top_k} --output-dir out 2>&1 | tee differential.log
 >>>
 output {
  File differential_csv = "out/differential.csv"
  File up_csv = "out/differential_up_top.csv"
  File down_csv = "out/differential_down_top.csv"
  File processed_h5ad = "out/cellxgene_slice.h5ad"
  File analysis_metadata = "out/analysis-metadata.json"
  File log = "differential.log"
 }
 runtime {
  docker: docker_image
  memory: memory_gb + "GB"
  disk_space: disk_space_gb + "GB"
  cpu: cpu_threads
 }
}

workflow SinglecellDifferential {
 input {
  File raw_counts_h5ad
  String groupby
  String case_group
  String control_group
  Int top_k = 100
 }
 String docker_image = "registry-vpc.miracle.ac.cn/auto-build/bioevidence-census-scanpy:20261112-fixed-tools-v2"
 String author_sha256 = "29137e84a8f4ca263bbb7d70e316e7eb0dcaab6b5069453736f5e31709074094"
 call Differential {
  input:
         author_sha256=author_sha256, docker_image=docker_image,
         raw_counts_h5ad=raw_counts_h5ad, groupby=groupby,
         case_group=case_group, control_group=control_group, top_k=top_k
 }
 output {
  File differential_csv=Differential.differential_csv
  File up_csv=Differential.up_csv
  File down_csv=Differential.down_csv
  File processed_h5ad=Differential.processed_h5ad
  File analysis_metadata=Differential.analysis_metadata
  File log=Differential.log
 }
}
