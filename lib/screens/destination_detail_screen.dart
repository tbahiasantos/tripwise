import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../data/anuncio_repository.dart';
import '../data/destino_repository.dart';
import '../data/oferta_repository.dart';
import '../data/plano_atual.dart';
import '../data/session.dart';
import '../models/anuncio.dart';
import '../models/destination.dart';
import '../models/oferta.dart';
import '../models/trip_preferences.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/primary_button.dart';
import '../widgets/tw_widgets.dart';
import 'trip_form_screen.dart';

/// Detalhe do destino com motivos do match e estimativa de gastos.
class DestinationDetailScreen extends StatefulWidget {
  final MatchResult match;

  const DestinationDetailScreen({super.key, required this.match});

  @override
  State<DestinationDetailScreen> createState() =>
      _DestinationDetailScreenState();
}

class _DestinationDetailScreenState extends State<DestinationDetailScreen> {
  bool _salvo = false;
  List<Oferta> _ofertas = const [];
  Anuncio? _anuncio;

  @override
  void initState() {
    super.initState();
    // READ: ofertas de parceiros afiliados para este destino.
    OfertaRepository.listarPorDestino(widget.match.destino.id).then((o) {
      if (mounted) setState(() => _ofertas = o);
    });
    // READ: anúncio patrocinado segmentado pelo destino (só no plano Grátis).
    if (!PlanoAtual.premium.value) {
      AnuncioRepository.paraDestino(widget.match.destino).then((a) {
        if (a == null || !mounted) return;
        setState(() => _anuncio = a);
        AnuncioRepository.registrar(a.id, Session.usuarioId); // impressão
      });
    }
    final id = Session.usuarioId;
    if (id != null) {
      // READ: o destino já está nos favoritos?
      DestinoRepository.isFavorito(id, widget.match.destino.id).then((fav) {
        if (mounted) setState(() => _salvo = fav);
      });
    }
  }

  /// CREATE/DELETE na tabela `favoritos`.
  Future<void> _alternarFavorito() async {
    final id = Session.usuarioId;
    if (id == null) return;
    final fav =
        await DestinoRepository.alternarFavorito(id, widget.match.destino.id);
    if (!mounted) return;
    setState(() => _salvo = fav);
    mostrarAviso(context,
        fav ? 'Destino salvo nos favoritos.' : 'Removido dos favoritos.');
  }

  /// CREATE em `cliques_oferta`: o clique no link de afiliado é o que gera a
  /// comissão. Na demonstração, o app só explica o que aconteceria.
  Future<void> _abrirOferta(Oferta o) async {
    final id = Session.usuarioId;
    if (id != null) await OfertaRepository.registrarClique(id, o.id);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.offWhite,
        title: Text(o.parceiro),
        content: Text(
            'Aqui o app abriria o site do parceiro pelo link de afiliado do TripWise (demonstração).\n\n'
            'Se a reserva for feita, o TripWise recebe ${o.comissaoPercent.toStringAsFixed(0)}% de comissão, sem custo extra para você.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Entendi'),
          ),
        ],
      ),
    );
  }

  /// Clique no anúncio: registra e explica o que aconteceria na versão final.
  Future<void> _abrirAnuncio(Anuncio a) async {
    await AnuncioRepository.registrar(a.id, Session.usuarioId, clicou: true);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.offWhite,
        title: Text(a.anunciante),
        content: const Text(
            'Aqui o app abriria a página do anunciante (demonstração).\n\n'
            'O anunciante paga para aparecer para quem pesquisa este destino ou este tipo de viagem. '
            'No plano Premium não há anúncios.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Entendi'),
          ),
        ],
      ),
    );
  }

  Widget _cartaoAnuncio(Anuncio a) => Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 8),
        child: Material(
          color: AppColors.creme,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _abrirAnuncio(a),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.amarelo,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text('ANÚNCIO',
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppColors.azulMarinho)),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text('Patrocinado por ${a.anunciante}',
                            style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(a.titulo,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(a.texto,
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.textSecondary)),
                  const SizedBox(height: 6),
                  Text('${a.chamada} →',
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.coralEscuro)),
                ],
              ),
            ),
          ),
        ),
      );

  static IconData _iconeTipo(String tipo) => switch (tipo) {
        'hospedagem' => Icons.hotel_outlined,
        'passeio' => Icons.hiking_outlined,
        'seguro' => Icons.health_and_safety_outlined,
        _ => Icons.flight_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final m = widget.match;
    final d = m.destino;
    final total = m.custo;
    final orcamento = m.orcamento;
    final uso = (total / orcamento).clamp(0.0, 1.0);
    final sobra = orcamento - total;

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          SizedBox(
            height: 220 + MediaQuery.paddingOf(context).top,
            child: Stack(
              children: [
                const Positioned.fill(
                    child: CustomPaint(painter: _BeachPainter())),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const TwBackButton(background: AppColors.offWhite),
                        TwIconButton(
                          icon: _salvo
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          tooltip: _salvo ? 'Remover dos salvos' : 'Salvar destino',
                          background: AppColors.offWhite,
                          foreground: AppColors.coralEscuro,
                          onPressed: _alternarFavorito,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 6, 24, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Eyebrow('${_estado(d.state)} · Brasil'),
                          const SizedBox(height: 2),
                          Text(d.name.toUpperCase(), style: AppText.display(46)),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.azulMarinho,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          Text('${m.percent}%',
                              style: AppText.display(28,
                                  color: AppColors.amarelo)),
                          Text('MATCH',
                              style: AppText.mono(10,
                                  color: AppColors.offWhite)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text('Por que combina (ou não) com você', style: AppText.label),
                const SizedBox(height: 8),
                for (final r in m.motivos)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        // "Passa R$ X do orçamento" é um alerta, não um ponto a favor.
                        r.startsWith('Passa ')
                            ? const Icon(Icons.error_outline_rounded,
                                color: AppColors.coralEscuro, size: 20)
                            : const Icon(Icons.check_rounded,
                                color: AppColors.verdePetroleo, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(r,
                              style: const TextStyle(
                                  fontSize: 14, color: Color(0xFF33495C))),
                        ),
                      ],
                    ),
                  ),
                if (d.melhorEpoca.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_month_outlined,
                            color: AppColors.verdePetroleo, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                              'Melhor época: ${d.melhorEpoca}${d.regiao.isEmpty ? '' : ' · ${d.regiao}'}',
                              style: const TextStyle(
                                  fontSize: 14, color: Color(0xFF33495C))),
                        ),
                      ],
                    ),
                  ),
                if (_anuncio != null) _cartaoAnuncio(_anuncio!),
                const SizedBox(height: 8),
                TwCard(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Flexible(
                            child: Text('ESTIMATIVA DE GASTOS',
                                style: AppText.display(24)),
                          ),
                          Text('${m.dias} ${m.dias == 1 ? 'dia' : 'dias'} · ${m.pessoas} ${m.pessoas == 1 ? 'pessoa' : 'pessoas'}',
                              style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      for (final c in d.costs)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                  c.unidade == 'noite'
                                      ? '${c.label} (${m.dias > 2 ? '${m.dias - 1} noites' : '1 noite'})'
                                      : c.label,
                                  style: const TextStyle(
                                      fontSize: 14,
                                      color: AppColors.textSecondary)),
                              Text(formatBRL(c.totalPara(dias: m.dias, pessoas: m.pessoas)),
                                  style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                      const DashedDivider(),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total',
                              style: TextStyle(fontWeight: FontWeight.w700)),
                          Text(formatBRL(total),
                              style: AppText.display(28,
                                  color: AppColors.coralEscuro)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(5),
                        child: LinearProgressIndicator(
                          value: uso,
                          minHeight: 10,
                          backgroundColor: AppColors.trilha,
                          color: sobra >= 0
                              ? AppColors.verdePetroleo
                              : AppColors.coralEscuro,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        sobra >= 0
                            ? '${(total / orcamento * 100).round()}% do seu orçamento · sobra ${formatBRL(sobra)}'
                            : 'Passa ${formatBRL(-sobra)} do seu orçamento',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Planejar esta viagem',
                  icon: Icons.arrow_forward_rounded,
                  onPressed: () => Navigator.of(context).pushNamed(
                      AppRoutes.tripForm,
                      arguments: TripFormArgs.nova(m)),
                ),
                if (_ofertas.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Text('RESERVE COM PARCEIROS', style: AppText.display(24)),
                  const SizedBox(height: 2),
                  const Text(
                    'Links de afiliados: o TripWise pode receber comissão, sem custo extra para você.',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 10),
                  for (final o in _ofertas)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: TwCard(
                        padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                        child: Row(
                          children: [
                            Icon(_iconeTipo(o.tipo),
                                color: AppColors.verdePetroleo, size: 24),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(o.titulo,
                                      style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 2),
                                  Text(
                                      '${o.parceiro} · a partir de ${formatBRL(o.precoAPartir)} ${o.unidadeTexto}',
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary)),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () => _abrirOferta(o),
                              style: TextButton.styleFrom(
                                  foregroundColor: AppColors.coralEscuro),
                              child: const Text('Ver oferta'),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _estado(String uf) => switch (uf) {
        'BA' => 'Bahia',
        'RJ' => 'Rio de Janeiro',
        'SP' => 'São Paulo',
        'MG' => 'Minas Gerais',
        'CE' => 'Ceará',
        'AL' => 'Alagoas',
        'PE' => 'Pernambuco',
        'MA' => 'Maranhão',
        'PR' => 'Paraná',
        'SC' => 'Santa Catarina',
        'RS' => 'Rio Grande do Sul',
        'MS' => 'Mato Grosso do Sul',
        _ => uf,
      };
}

/// Ilustração simples de praia (sol, morros, mar e coqueiro).
class _BeachPainter extends CustomPainter {
  const _BeachPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.turquesa);
    canvas.drawCircle(
        Offset(w * 0.69, h * 0.44), 46, Paint()..color = AppColors.amarelo);

    final morros = Path()
      ..moveTo(0, h * 0.68)
      ..lineTo(w * 0.23, h * 0.42)
      ..lineTo(w * 0.38, h * 0.6)
      ..lineTo(w * 0.55, h * 0.38)
      ..lineTo(w * 0.77, h * 0.65)
      ..lineTo(w, h * 0.5)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(morros, Paint()..color = AppColors.verdePetroleo);

    Path onda(double y, double amp) => Path()
      ..moveTo(0, y)
      ..cubicTo(w * 0.18, y - amp, w * 0.33, y + amp, w * 0.51, y)
      ..cubicTo(w * 0.69, y - amp, w * 0.85, y - amp / 2, w, y)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(onda(h * 0.77, 20),
        Paint()..color = AppColors.azulMarinho.withValues(alpha: 0.9));
    canvas.drawPath(onda(h * 0.87, 16), Paint()..color = AppColors.offWhite);

    final tronco = Paint()
      ..color = AppColors.azulMarinho
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final topo = Offset(w * 0.19, h * 0.47);
    canvas.drawPath(
        Path()
          ..moveTo(w * 0.15, h * 0.78)
          ..quadraticBezierTo(w * 0.16, h * 0.6, topo.dx, topo.dy),
        tronco);
    for (final folha in [
      Offset(topo.dx - 32, topo.dy + 12),
      Offset(topo.dx + 30, topo.dy - 2),
      Offset(topo.dx - 22, topo.dy - 18),
      Offset(topo.dx + 8, topo.dy - 26),
    ]) {
      canvas.drawPath(
          Path()
            ..moveTo(topo.dx, topo.dy)
            ..quadraticBezierTo((topo.dx + folha.dx) / 2,
                (topo.dy + folha.dy) / 2 - 10, folha.dx, folha.dy),
          tronco);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
