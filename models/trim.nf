process TRIM {
  tag "$gid:$sample CUTADAPT"

  input:
  tuple val(gid), val(sample), path(reads)     // reads = [r1, r2] of ONE sample

  output:
  tuple val(gid), val(sample), path("*_1.trim.fq.gz"), path("*_2.trim.fq.gz"), emit: reads
  path "*.cutadapt.json", emit: json

  script:
  """
  cutadapt -a AAGTCGGAGGCCAAGCGGTCTTAGGAAGACAA \\
           -A AAGTCGGATCGTAGCCATGTCGTTCTGTGAGCCAAGGAGTTG \\
           --poly-a -q 20 --trim-n --nextseq-trim=20 -n 3 -m 35:35 -j ${task.cpus} \\
           --json ${sample}.cutadapt.json \\
           -o ${sample}_1.trim.fq.gz -p ${sample}_2.trim.fq.gz \\
           ${reads[0]} ${reads[1]}
  """

  stub:
  """
  echo "group: ${gid}  sample: ${sample}"
  echo "files: ${reads}"
  touch ${sample}_1.trim.fq.gz ${sample}_2.trim.fq.gz ${sample}.cutadapt.json
  """
}
