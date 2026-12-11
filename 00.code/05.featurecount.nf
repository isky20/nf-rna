process FEATURECOUNT {
    container 'quay.io/biocontainers/subread:2.0.6--he4a0461_2'

    publishDir "${params.outdir}/counts", mode: 'copy', pattern: "*.txt"
    publishDir "${params.outdir}/counts", mode: 'copy', pattern: "*.txt.summary"


    input:
    path(bams)
    path(gtf)

    output:
    path("all_samples.counts_${params.outdir}.txt"),         emit: counts
    path("all_samples.counts_${params.outdir}.txt.summary"), emit: summary

    script:
    """
    featureCounts -T ${task.cpus} -p --countReadPairs -t exon -g gene_id -s 0 -a ${gtf} -o all_samples.counts_${params.outdir}.txt ${bams}
    """
}
