-- ==============================================================================
-- SIRA V2 - ESQUEMA COMPLETO DE BASE DE DATOS PARA SUPABASE (POSTGRESQL)
-- Empresa: BILUZ | RUC: 20611276428
-- ==============================================================================
-- Instrucciones:
-- 1. Ve a tu proyecto en Supabase (https://supabase.com/dashboard)
-- 2. Abre el "SQL Editor" en el menú izquierdo.
-- 3. Pega todo este contenido y presiona "Run" (Ejecutar).
-- 4. Copia tu "Project URL" y "anon public key" desde Project Settings > API.
-- ==============================================================================

-- 1. TABLA: MOVIMIENTOS (Cobros y Tickets de Ventanilla)
CREATE TABLE IF NOT EXISTS public.movimientos (
    id TEXT PRIMARY KEY,                       -- Ej: OP-0001
    fecha DATE NOT NULL,                      -- Formato ISO: YYYY-MM-DD
    hora TEXT NOT NULL,                       -- Ej: 14:35
    cliente TEXT NOT NULL,                    -- Nombre o Razón Social del cliente
    doc TEXT,                                 -- DNI (8) o RUC (11)
    servicio TEXT NOT NULL,                   -- Concepto o trámite facturado
    monto NUMERIC(12, 2) NOT NULL DEFAULT 0.00,
    metodo TEXT NOT NULL DEFAULT 'Efectivo',  -- Efectivo, Yape, Plin, Transferencia BCP, etc.
    estado TEXT NOT NULL DEFAULT 'Completado',-- Completado, Anulado, Pendiente
    operador_id TEXT NOT NULL DEFAULT 'op-1', -- op-1 (Alexander Vivar), op-2 (Luz Rodriguez)
    operador_nombre TEXT NOT NULL DEFAULT 'Alexander Vivar',
    detalles JSONB DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ DEFAULT TIMEZONE('utc'::text, NOW())
);

-- 2. TABLA: GASTOS (Gastos Menores y Salidas de Caja)
CREATE TABLE IF NOT EXISTS public.gastos (
    id TEXT PRIMARY KEY,                       -- Ej: GAS-0001
    fecha DATE NOT NULL,
    hora TEXT NOT NULL,
    concepto TEXT NOT NULL,
    monto NUMERIC(12, 2) NOT NULL DEFAULT 0.00,
    categoria TEXT DEFAULT 'Operativo',       -- Operativo, Suministros, Servicios, etc.
    autorizado_por TEXT DEFAULT 'Administrador',
    operador_id TEXT NOT NULL DEFAULT 'op-1',
    created_at TIMESTAMPTZ DEFAULT TIMEZONE('utc'::text, NOW())
);

-- 3. TABLA: CIERRES_CAJA (Arqueos y Cierres Diarios por Operador)
CREATE TABLE IF NOT EXISTS public.cierres_caja (
    id TEXT PRIMARY KEY,                       -- Ej: CIERRE-2026-10-23-op-1
    fecha DATE NOT NULL,
    operador_id TEXT NOT NULL,
    operador_nombre TEXT NOT NULL,
    turno TEXT DEFAULT 'Turno Principal',
    total_ingresos NUMERIC(12, 2) NOT NULL DEFAULT 0.00,
    total_gastos NUMERIC(12, 2) NOT NULL DEFAULT 0.00,
    efectivo_esperado NUMERIC(12, 2) NOT NULL DEFAULT 0.00,
    efectivo_contado NUMERIC(12, 2) NOT NULL DEFAULT 0.00,
    diferencia NUMERIC(12, 2) NOT NULL DEFAULT 0.00,
    estado TEXT NOT NULL DEFAULT 'Abierta',    -- Abierta, Cuadrada, Con Faltante, Con Sobrante
    cerrado BOOLEAN NOT NULL DEFAULT FALSE,
    hora_cierre TEXT,
    created_at TIMESTAMPTZ DEFAULT TIMEZONE('utc'::text, NOW()),
    CONSTRAINT uq_fecha_operador UNIQUE (fecha, operador_id)
);

-- 4. TABLA: CLIENTES (Directorio de Ventanilla - Aislado por Operador)
CREATE TABLE IF NOT EXISTS public.clientes (
    id TEXT PRIMARY KEY,                       -- Ej: CLI-0001
    doc TEXT,                                 -- DNI o RUC
    nombre TEXT NOT NULL,
    tipo TEXT DEFAULT 'Persona Natural',      -- Persona Natural, Persona Jurídica
    telefono TEXT,
    email TEXT,
    operador_id TEXT NOT NULL DEFAULT 'op-1', -- Independiente por operador (Alexander vs Luz)
    created_at TIMESTAMPTZ DEFAULT TIMEZONE('utc'::text, NOW())
);

-- 5. TABLA: CLIENTES_EXTERNOS (CRM Tributario & Clave SOL - Módulo Independiente)
CREATE TABLE IF NOT EXISTS public.clientes_externos (
    id TEXT PRIMARY KEY,                       -- Ej: EXT-0001
    ruc TEXT NOT NULL,                        -- RUC de 11 dígitos
    razon_social TEXT NOT NULL,
    usuario_sol TEXT,                         -- Usuario secundario SOL SUNAT
    clave_sol TEXT,                           -- Clave SOL SUNAT
    regimen TEXT DEFAULT 'NRUS',              -- NRUS, RER, RMT, RG
    telefono TEXT,                            -- Celular / WhatsApp
    encargado TEXT,                           -- Asesor o contador asignado
    declaracion_anual TEXT,                   -- Ej: Ej 2026
    servicios_activos JSONB DEFAULT '{"sire": true, "plame": false, "pdt621": true, "afp_net": false, "cuenta_detraccion": false}'::jsonb,
    estado_declaracion TEXT DEFAULT 'Por Declarar', -- Declarado, Por Declarar
    detalles TEXT,
    created_at TIMESTAMPTZ DEFAULT TIMEZONE('utc'::text, NOW())
);

-- 6. TABLA: TICKET_CONFIG (Plantilla y Personalización de Tickets Térmicos)
CREATE TABLE IF NOT EXISTS public.ticket_config (
    id TEXT PRIMARY KEY DEFAULT 'default',
    empresa_nombre TEXT NOT NULL DEFAULT 'BILUZ',
    empresa_ruc TEXT NOT NULL DEFAULT '20611276428',
    subtitulo TEXT DEFAULT 'Estudio Contable y Soluciones Digitales',
    direccion TEXT DEFAULT 'Ventanilla Principal de Atención',
    telefono TEXT DEFAULT '974 595 154',
    titulo_ticket TEXT DEFAULT 'TICKET DE ATENCIÓN Y COBRO',
    mensaje_gracias TEXT DEFAULT '¡Gracias por su preferencia!',
    pie_pagina TEXT DEFAULT 'BILUZ - Tu aliado estratégico',
    mostrar_cajero BOOLEAN NOT NULL DEFAULT TRUE,
    mostrar_desglose_igv BOOLEAN NOT NULL DEFAULT TRUE,
    updated_at TIMESTAMPTZ DEFAULT TIMEZONE('utc'::text, NOW())
);

-- Insertar configuración por defecto del ticket si no existe
INSERT INTO public.ticket_config (id, empresa_nombre, empresa_ruc, subtitulo, direccion, telefono, titulo_ticket, mensaje_gracias, pie_pagina, mostrar_cajero, mostrar_desglose_igv)
VALUES ('default', 'BILUZ', '20611276428', 'Estudio Contable y Soluciones Digitales', 'Ventanilla Principal de Atención', '974 595 154', 'TICKET DE ATENCIÓN Y COBRO', '¡Gracias por su preferencia!', 'BILUZ - Tu aliado estratégico', TRUE, TRUE)
ON CONFLICT (id) DO NOTHING;

-- ==============================================================================
-- 7. ÍNDICES DE RENDIMIENTO
-- ==============================================================================
CREATE INDEX IF NOT EXISTS idx_movimientos_fecha ON public.movimientos(fecha);
CREATE INDEX IF NOT EXISTS idx_movimientos_operador ON public.movimientos(operador_id);
CREATE INDEX IF NOT EXISTS idx_gastos_fecha ON public.gastos(fecha);
CREATE INDEX IF NOT EXISTS idx_cierres_fecha ON public.cierres_caja(fecha);
CREATE INDEX IF NOT EXISTS idx_clientes_operador ON public.clientes(operador_id);
CREATE INDEX IF NOT EXISTS idx_clientes_externos_ruc ON public.clientes_externos(ruc);

-- ==============================================================================
-- 8. POLÍTICAS DE SEGURIDAD (Row Level Security - RLS)
-- Permite lectura y escritura desde la aplicación web con la anonKey de Supabase.
-- ==============================================================================
ALTER TABLE public.movimientos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.gastos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cierres_caja ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.clientes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.clientes_externos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ticket_config ENABLE ROW LEVEL SECURITY;

-- Políticas permisivas para rol 'anon'
DROP POLICY IF EXISTS "anon_movimientos" ON public.movimientos;
CREATE POLICY "anon_movimientos" ON public.movimientos FOR ALL TO anon USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "anon_gastos" ON public.gastos;
CREATE POLICY "anon_gastos" ON public.gastos FOR ALL TO anon USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "anon_cierres_caja" ON public.cierres_caja;
CREATE POLICY "anon_cierres_caja" ON public.cierres_caja FOR ALL TO anon USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "anon_clientes" ON public.clientes;
CREATE POLICY "anon_clientes" ON public.clientes FOR ALL TO anon USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "anon_clientes_externos" ON public.clientes_externos;
CREATE POLICY "anon_clientes_externos" ON public.clientes_externos FOR ALL TO anon USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "anon_ticket_config" ON public.ticket_config;
CREATE POLICY "anon_ticket_config" ON public.ticket_config FOR ALL TO anon USING (true) WITH CHECK (true);

-- ==============================================================================
-- 9. HABILITAR SINCRONIZACIÓN EN TIEMPO REAL (REALTIME)
-- Permite que los cambios se transmitan instantáneamente entre dispositivos.
-- ==============================================================================
ALTER PUBLICATION supabase_realtime ADD TABLE public.movimientos;
ALTER PUBLICATION supabase_realtime ADD TABLE public.gastos;
ALTER PUBLICATION supabase_realtime ADD TABLE public.cierres_caja;
ALTER PUBLICATION supabase_realtime ADD TABLE public.clientes;
ALTER PUBLICATION supabase_realtime ADD TABLE public.clientes_externos;
ALTER PUBLICATION supabase_realtime ADD TABLE public.ticket_config;
