process TRIM_ADAPTOR {
  tag "$sample"
  publishDir "${params.outdir}/trim", mode: 'copy'

  input:
  tuple val(sample), path(r1), path(r2)

  output:
  tuple val(sample), path("${sample}_R1.trim.fq.gz"), path("${sample}_R2.trim.fq.gz")

  script:
  """
  cutadapt \
      -a AAGTCGGAGGCCAAGCGGTCTTAGGAAGACAA \
      -A AAGTCGGATCGTAGCCATGTCGTTCTGTGAGCCAAGGAGTTG  \
      --poly-a \
      -q 20 --trim-n \
      --nextseq-trim=20 \
      -n 3 \
      -m 35:35 -j ${task.cpus} \
      --json ${sample}.cutadapt.json \
      -o ${sample}_R1.trim.fq.gz -p ${sample}_R2.trim.fq.gz \
      ${r1} ${r2}
  """
}
