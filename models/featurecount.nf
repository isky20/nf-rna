process COUNT {
    tag "$batch"
    publishDir "${params.outdir}/counts", mode: 'copy', pattern: "*.txt"     
    publishDir "${params.outdir}/counts_summary", mode: 'copy', pattern: "*.txt.summary"


    input:
    tuple val(batch) , path(bams)
    path(gtf)

    output:
    path("${batch}_counts.txt"),  emit: counts
    path("${batch}_counts.txt.summary"), emit: summary

    script:
    """
    featureCounts -T ${task.cpus} -p --countReadPairs -t exon -g gene_id -s 0 -a ${gtf} -o ${batch}_counts.txt ${bams}
    """
    
    stub:
    """
    echo "group: ${bams}"
    echo "files: ${batch} gft: ${gtf}"
    touch ${batch}_counts.txt
    touch ${batch}_counts.txt.summary
    """
}