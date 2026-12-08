process ALIGN_STAR {
    tag "$sample"
    publishDir "${params.outdir}/bam", mode: 'copy', pattern: "*.bam"

    input:
    tuple val(sample), path(r1), path(r2)
    path(index)
    path(gtf)

    output:
    tuple val(sample), path("${sample}_Aligned.sortedByCoord.out.bam"), emit: bam

    script:
    """
    
    STAR \\
        --runThreadN ${task.cpus} \\
       --genomeDir ${index} \\
        --sjdbGTFfile ${gtf} \\
        --readFilesIn ${r1} ${r2} \\
        --readFilesCommand zcat \\
        --outSAMtype BAM SortedByCoordinate \\
        --outSAMattributes NH HI AS NM \\
        --quantMode GeneCounts \\
        --outFileNamePrefix ${sample}_ \\
       --runMode alignReads

    """
}
