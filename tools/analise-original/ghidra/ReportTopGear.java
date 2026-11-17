// Relatório da análise do Top Gear depois do SeedTopGear: contagens, funções que disparam
// DMA (escrita em $420B, MDMAEN) e o reset decompilado. Saída em linhas "TG ..." no stdout.
// Uso: analyzeHeadless ... -postScript ReportTopGear.java
// Privado e educacional (ADR-0002): nada daqui entra no jogo.
// @category TOP_RACER

import java.util.TreeMap;
import java.util.TreeSet;

import ghidra.app.decompiler.DecompInterface;
import ghidra.app.decompiler.DecompileResults;
import ghidra.app.script.GhidraScript;
import ghidra.program.model.listing.Function;
import ghidra.program.model.listing.Instruction;
import ghidra.program.model.listing.InstructionIterator;
import ghidra.program.model.scalar.Scalar;

public class ReportTopGear extends GhidraScript {

    // Registrador de I/O do SNES: 16 bits (STA !$420b; o banco vem do DBR, que o Ghidra não
    // conhece, por isso ele não cria referência) ou 24 bits num banco que espelha o sistema.
    private static boolean isIo(long v, int reg) {
        long bank = (v >> 16) & 0xFF;
        boolean sysBank = bank <= 0x3F || (bank >= 0x80 && bank <= 0xBF);
        return v <= 0xFFFFFFL && sysBank && (v & 0xFFFF) == reg;
    }

    @Override
    protected void run() throws Exception {
        long nInstr = currentProgram.getListing().getNumInstructions();
        int nFunc = currentProgram.getFunctionManager().getFunctionCount();
        println("TG instrucoes " + nInstr);
        println("TG funcoes " + nFunc);

        TreeMap<String, TreeSet<String>> io = new TreeMap<>();
        String[][] regs = {{"420B", "DMA (MDMAEN)"}, {"420C", "HDMA (HDMAEN)"},
            {"2104", "OAM (sprites)"}, {"2118", "VRAM"}, {"2122", "CGRAM (paleta)"}};
        InstructionIterator it = currentProgram.getListing().getInstructions(true);
        while (it.hasNext() && !monitor.isCancelled()) {
            Instruction ins = it.next();
            if (!ins.getMnemonicString().toUpperCase().startsWith("ST") || ins.getNumOperands() < 1) {
                continue;  // só escritas (STA/STX/STY/STZ)
            }
            for (Object op : ins.getOpObjects(0)) {
                if (!(op instanceof Scalar)) {
                    continue;
                }
                long v = ((Scalar) op).getUnsignedValue();
                for (String[] r : regs) {
                    if (isIo(v, Integer.parseInt(r[0], 16))) {
                        Function f = getFunctionContaining(ins.getAddress());
                        String who = f == null ? "(sem funcao) " + ins.getAddress() : f.getName();
                        io.computeIfAbsent("$" + r[0] + " " + r[1], k -> new TreeSet<>()).add(who);
                    }
                }
            }
        }
        for (String k : io.keySet()) {
            println("TG escreve " + k + ": " + String.join(", ", io.get(k)));
        }

        Function reset = getFunctionAt(toAddr(0x808000L));
        if (reset != null) {
            DecompInterface d = new DecompInterface();
            d.openProgram(currentProgram);
            DecompileResults res = d.decompileFunction(reset, 60, monitor);
            if (res.decompileCompleted()) {
                String[] lines = res.getDecompiledFunction().getC().split("\n");
                // pula as declarações de variáveis: o corpo começa depois da primeira linha vazia após "{"
                int ini = 0;
                for (int i = 0; i < lines.length; i++) {
                    if (lines[i].trim().equals("{")) { ini = i + 1; break; }
                }
                while (ini < lines.length && !lines[ini].trim().isEmpty()) { ini++; }
                println("TG reset decompilado (" + lines.length + " linhas; corpo a partir da " + ini + ", 40 linhas):");
                for (int i = ini; i < Math.min(ini + 40, lines.length); i++) {
                    println("TG | " + lines[i]);
                }
            } else {
                println("TG reset: decompilacao falhou: " + res.getErrorMessage());
            }
            d.dispose();
        }
    }
}
