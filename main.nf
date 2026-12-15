nextflow.enable.dsl = 2



workflow {

    channel.fromFilePairs("${params.reads_dir}/*_{1,2}.fq.gz")    
        .map { sample, files ->
        def btch = sample.split('_')[0]
        tuple(btch,tuple(sample, tuple(files[0], files[1])))}
        .groupTuple()
        .flatMap { btch, items ->
            items.sort { items[0] }
                .collate(2)
                .withIndex()
                .collect { chunk, i -> tuple("${btch}.g${i + 1}", chunk) }
        }
        .set{ g1}
    
    trim_in = g1.flatMap { gid, items ->
        items.collect { id, files -> tuple(gid, id, files) }    // one item per sample, with its sample id
    }
        
    
    
    TRIM(trim_in)
    
    channel.value(file(params.star_index)).set {index_dir_ch}
    channel.value(file(params.gtf)).set {gtf_ch} 
    
    ALIGN_STAR(TRIM.out.reads,index_dir_ch,gtf_ch)

   
    ALIGN_STAR.out.bam
    .map { gid, _sample, bam -> tuple(gid, bam) }
    .groupTuple()
    .map { batch, bams -> tuple(batch, bams.sort { bam -> bam.name }) }
    .set {featurebam}

    COUNT(featurebam, gtf_ch)
}


include { TRIM } from '/home/projectadmin/isky20/01.projects/phi_v2/models/trim.nf'
include { ALIGN_STAR } from '/home/projectadmin/isky20/01.projects/phi_v2/models/star.nf'
include { COUNT } from '/home/projectadmin/isky20/01.projects/phi_v2/models/featurecount.nf'

workflow.onComplete {
    def msg = """
    Pipeline finished
    -----------------
    Status      : ${workflow.success ? 'SUCCESS' : 'FAILED'}
    Started     : ${workflow.start}
    Completed   : ${workflow.complete}
    Duration    : ${workflow.duration}
    Exit status : ${workflow.exitStatus}
    Error       : ${workflow.errorMessage ?: '-'}
    Work dir    : ${workflow.workDir}
    Results     : ${params.outdir}
    Command     : ${workflow.commandLine}
    """.stripIndent()

    println msg
    file(params.outdir).mkdirs()
    file("${params.outdir}/run_summary.txt").text = msg
}

workflow.onError {
    println "Pipeline stopped: ${workflow.errorMessage}"
}