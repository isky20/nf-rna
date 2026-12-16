nextflow.enable.dsl = 2



workflow {

    channel.fromFilePairs("${params.reads_dir}/*_{1,2}.fq.gz")
        .map { sample, files ->
            def btch = sample.split('_')[0]
            tuple(btch, tuple(sample, tuple(files[0], files[1])))
        }
        .groupTuple() 
        .flatMap { btch, items ->
            items.sort { it[0] }
                .collate(5)        // no > 5 samples per batch                                
                .withIndex()
                .collect { item, i -> tuple("${btch}.g${i + 1}".toString(), item) }   
        }  
        .set { g1 }
    
    trim_in = g1.flatMap { gid, items ->
        items.collect { id, files -> tuple(gid, id, files) }
    }

    TRIM(trim_in)

    channel.value(file(params.star_index)).set { index_dir_ch }
    channel.value(file(params.gtf)).set { gtf_ch }

    ALIGN_STAR(TRIM.out.reads, index_dir_ch, gtf_ch)

    group_sizes = g1.map { gid, items -> tuple(gid, items.size()) }       // NEW
    group_sizes
    ALIGN_STAR.out.bam
        .map { gid, _sample, bam -> tuple(gid, bam) }
        .combine(group_sizes, by: 0)                                      // NEW
        .map { gid, bam, n -> tuple(groupKey(gid, n), bam) }             // NEW
        .groupTuple()
        .map { key, bams -> tuple(key.toString(), bams.sort { bam -> bam.name }) }   // CHANGED
        .view() 
        .set { featurebam }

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
