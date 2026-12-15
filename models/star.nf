process ALIGN_STAR {
    tag "$gid:$sample STAR"
    //publishDir "${params.outdir}/bam", mode: 'copy', pattern: "*.bam"

    input:
    tuple val(gid), val(sample), path(read1), path(read2)
    path(index)
    path(gtf)

    output:
    tuple val(gid), val(sample), path("${sample}_Aligned.sortedByCoord.out.bam"), emit: bam
    path "${sample}_Log.final.out",       emit: log
    path "${sample}_ReadsPerGene.out.tab", emit: counts
    path "${sample}_SJ.out.tab",           emit: sj
    
    script:
    """
    
    STAR \\
        --runThreadN ${task.cpus} \\
       --genomeDir ${index} \\
        --sjdbGTFfile ${gtf} \\
        --readFilesIn ${read1} ${read2} \\
        --readFilesCommand zcat \\
        --outSAMtype BAM SortedByCoordinate \\
        --outSAMattributes NH HI AS NM \\
        --quantMode GeneCounts \\
        --outFileNamePrefix ${sample}_ \\
       --runMode alignReads

    """
    stub:
    """
    echo "group: ${gid}  sample: ${sample}"
    echo "files: ${read1} ${read2}"
    touch ${sample}_Aligned.sortedByCoord.out.bam
    touch ${sample}_Log.final.out
    touch ${sample}_ReadsPerGene.out.tab
    touch ${sample}_SJ.out.tab
    """
}