process FEATURECOUNT {

    publishDir "${params.outdir}/counts", mode: 'copy', pattern: "*.txt"
    publishDir "${params.outdir}/counts", mode: 'copy', pattern: "*.txt.summary"


    input:
    path(bams)
    path(gtf)

    output:
    path("all_samples.counts.txt"),         emit: counts
    path("all_samples.counts.txt.summary"), emit: summary

    script:
    """
    featureCounts -T ${task.cpus} -p --countReadPairs -t exon -g gene_id -s 0 -a ${gtf} -o all_samples.counts.txt ${bams}
    """
}
