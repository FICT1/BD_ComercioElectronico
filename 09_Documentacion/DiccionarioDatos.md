# Diccionario resumido de objetos — ComercioElectronicoDB

| Objeto | Tipo | Propósito |
|---|---|---|
| Clientes | Tabla | Datos del cliente (email único) |
| Direcciones | Tabla | Varias direcciones de entrega por cliente |
| Categorias | Tabla | Organización del catálogo |
| Productos | Tabla | Precio, costo, stock y estado del producto |
| Pedidos | Tabla | Cabecera del pedido, estado y total |
| DetallePedido | Tabla | Líneas del pedido (Subtotal calculado) |
| Pagos | Tabla | Pagos/abonos por pedido |
| Transportistas | Tabla | Empresas de envío |
| Envios | Tabla | Envío asociado a un pedido preparado |
| AuditoriaPedidos | Tabla | Bitácora de cambios de pedidos |
| fn_EstadoStock | Función | Clasifica existencias (Agotado/Bajo/Normal/Alto) |
| fn_SaldoPedido | Función | Total menos pagos recibidos |
| vw_ProductosMasVendidos | Vista | Ranking de productos por volumen de ventas |
| vw_EstadoPagosPedidos | Vista | Total, pagado, saldo y bandera de pagado |
| vw_StockProductos | Vista | Stock con nivel |
| tt_ItemsPedido | Tipo de tabla | Parámetro con productos/cantidades |
| sp_ConsultarPedidos | Procedimiento | Búsqueda por cliente, estado, fecha, pedido |
| sp_RegistrarPedido | Procedimiento | Crea pedido con validaciones |
| sp_RegistrarPago | Procedimiento | Registra pago validando saldo |
| sp_CambiarEstadoPedido | Procedimiento | Ciclo de vida con transiciones válidas |
| sp_CrearEnvio | Procedimiento | Asocia pedido preparado a envío |
| sp_CancelarPedidosVencidos | Procedimiento | Cancela pendientes vencidos (Job) |
| sp_TopProductos | Procedimiento | Productos más vendidos |
| sp_AlertaStockBajo | Procedimiento | Correo por stock crítico (Job) |
| trg_DetallePedido_Reglas | Trigger | Valida stock, descuenta existencia, recalcula total |
| trg_Pagos_Estado | Trigger | Marca Pagado solo si pagos >= total |
| trg_Pedidos_Auditoria | Trigger | Auditoría de pedidos |
| syn_TarifasEnvio | Sinónimo | Tarifas en LogisticaDB (Nodo B) |
| Job_Mantenimiento_Comercio | Job | Respaldo, cancelación, índices, alerta |
