	.section .text.mcore, "ax"
	.global mcore_entry
	.balign 64

/* diem vao cua loi a53 so 1..3 sau reset (el3, mmu tat): bat fpu, smp, dung chung bang mmu cua loi 0, lay stack rieng roi goi mcore_main(so loi) */
mcore_entry:
	mrs	x0, MPIDR_EL1
	and	x0, x0, #0xFF
	msr	CPTR_EL3, xzr
	ldr	x1, =0x00000C0E
	msr	SCR_EL3, x1
	ldr	x1, =0x80CA000
	msr	S3_1_C15_C2_0, x1
	mrs	x1, S3_1_C15_C2_1
	orr	x1, x1, #(1 << 6)
	msr	S3_1_C15_C2_1, x1
	isb
	tlbi	ALLE3
	ic	IALLU
	dsb	sy
	isb
	ldr	x1, =MMUTableL0
	msr	TTBR0_EL3, x1
	ldr	x1, =0x000000BB0400FF44
	msr	MAIR_EL3, x1
	ldr	x1, =0x80823518
	msr	TCR_EL3, x1
	isb
	ldr	x1, =_vector_table
	msr	VBAR_EL3, x1
	ldr	x1, =mcore_stack
	lsl	x2, x0, #16
	add	x1, x1, x2
	mov	sp, x1
	ldr	x1, =0x0000100D
	msr	SCTLR_EL3, x1
	dsb	sy
	isb
	bl	mcore_main
1:	wfe
	b	1b
