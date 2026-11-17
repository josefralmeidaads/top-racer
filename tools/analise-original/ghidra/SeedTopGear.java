// Semeia o código do Top Gear (SNES, LoROM) antes da análise automática do Ghidra.
// Sozinha, a análise não desmonta nada: o 65816 decodifica conforme os flags M/X/E,
// e o vetor de NMI aponta para a RAM ($00:0000), onde o jogo grava "JML $0F:8000"
// em tempo de execução (lido no emulador; ver docs/referencia/analise-top-gear.md, §11).
// Uso: analyzeHeadless ... -import <rom> -loader SnesRomLoader -preScript SeedTopGear.java
// Precisa da extensão ghidra-snes (linguagem 65816:LE:24:snes). Privado e educacional (ADR-0002).
// @category TOP_RACER

import java.math.BigInteger;

import ghidra.app.script.GhidraScript;
import ghidra.program.model.address.Address;
import ghidra.program.model.lang.Register;
import ghidra.program.model.listing.ProgramContext;

public class SeedTopGear extends GhidraScript {

    private void seed(long addr, int mf, int xf, int ef, String name) throws Exception {
        Address a = toAddr(addr);
        ProgramContext ctx = currentProgram.getProgramContext();
        String[] regs = {"ctx_MF", "ctx_XF", "ctx_EF"};
        int[] vals = {mf, xf, ef};
        for (int i = 0; i < regs.length; i++) {
            Register r = ctx.getRegister(regs[i]);
            ctx.setValue(r, a, a, BigInteger.valueOf(vals[i]));
        }
        disassemble(a);
        if (getFunctionAt(a) == null) {
            createFunction(a, name);
        }
        println("TG semente " + name + " em " + a + " (MF=" + mf + " XF=" + xf + " EF=" + ef + ")");
    }

    @Override
    protected void run() throws Exception {
        // reset: o vetor de emulação ($FFFC) aponta para $8000; o CPU liga em modo emulação
        seed(0x808000L, 1, 1, 1, "reset");
        // NMI real: JML $0F:8000 gravado na RAM; canônico LoROM = $8F:8000; começa com REP #$34
        seed(0x8F8000L, 0, 0, 0, "nmi_real");
    }
}
