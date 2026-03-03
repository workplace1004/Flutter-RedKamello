import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';

class SuperAdminDashboardScreen extends StatefulWidget {
  const SuperAdminDashboardScreen({super.key});

  @override
  State<SuperAdminDashboardScreen> createState() => _SuperAdminDashboardScreenState();
}

class _SuperAdminDashboardScreenState extends State<SuperAdminDashboardScreen> {
  Widget _buildEmptyState(IconData icon, String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _onRefresh() async {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Summary Cards
            _buildSummaryCards(),
            const SizedBox(height: 24),
            // Orders Chart
            _buildOrdersChart(),
            const SizedBox(height: 24),
            // Orders by Status Pie Chart
            _buildOrdersByStatusPieChart(),
            const SizedBox(height: 24),
            // Providers Chart
            _buildProvidersChart(),
            const SizedBox(height: 24),
            // Products Chart
            _buildProductsChart(),
            const SizedBox(height: 24),
            // Revenue Chart
            _buildRevenueChart(),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCards() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('orders').snapshots(),
      builder: (context, ordersSnapshot) {
        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('providers').snapshots(),
          builder: (context, providersSnapshot) {
            return StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('products').snapshots(),
              builder: (context, productsSnapshot) {
                final totalOrders = ordersSnapshot.data?.docs.length ?? 0;
                
                final pendingOrders = ordersSnapshot.data?.docs
                    .where((doc) {
                      final s = ((doc.data() as Map)['status'] as String?)?.toLowerCase().trim();
                      return s == 'pending' || s == 'received';
                    })
                    .length ?? 0;

                return Row(
                  children: [
                    Expanded(
                      child: _buildSummaryCard(
                        'Total Pedidos',
                        totalOrders.toString(),
                        Icons.shopping_cart,
                        Colors.blue,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildSummaryCard(
                        'Pedidos Pendientes',
                        pendingOrders.toString(),
                        Icons.pending,
                        Colors.orange,
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildSummaryCard(String title, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: color, size: 32),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrdersChart() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pedidos por Día (Últimos 7 días)',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('orders')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (!snapshot.hasData) {
                    return _buildEmptyState(
                      Icons.bar_chart_outlined,
                      'No hay pedidos disponibles',
                    );
                  }

                  final orders = snapshot.data!.docs;
                  final now = DateTime.now();
                  // Last 7 days: index 0 = 6 days ago, 6 = today
                  final dailyCounts = List<int>.filled(7, 0);

                  for (var doc in orders) {
                    final data = doc.data() as Map;
                    final created = (data['created_at'] as Timestamp?)?.toDate() ?? (data['createdAt'] as Timestamp?)?.toDate();
                    if (created != null) {
                      final daysDiff = now.difference(created).inDays;
                      if (daysDiff >= 0 && daysDiff <= 6) {
                        dailyCounts[6 - daysDiff] += 1;
                      }
                    }
                  }

                  final hasData = dailyCounts.any((v) => v > 0);
                  if (!hasData) {
                    return _buildEmptyState(
                      Icons.bar_chart_outlined,
                      'No hay pedidos en los últimos 7 días',
                    );
                  }

                  final maxValue = dailyCounts.reduce((a, b) => a > b ? a : b);
                  final dateLabels = <int, String>{};
                  for (var i = 0; i < 7; i++) {
                    final d = now.subtract(Duration(days: 6 - i));
                    dateLabels[i] = '${d.day}/${d.month}';
                  }

                  return BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      maxY: maxValue.toDouble() + 1,
                      barTouchData: BarTouchData(enabled: false),
                      titlesData: FlTitlesData(
                        show: true,
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              final idx = value.toInt();
                              if (idx >= 0 && idx < 7 && dateLabels.containsKey(idx)) {
                                return Text(dateLabels[idx]!, style: const TextStyle(fontSize: 10));
                              }
                              return const Text('');
                            },
                          ),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 40,
                            getTitlesWidget: (value, meta) {
                              return Text(
                                value.toInt().toString(),
                                style: const TextStyle(fontSize: 10),
                              );
                            },
                          ),
                        ),
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                      ),
                      gridData: FlGridData(show: true),
                      borderData: FlBorderData(show: true),
                      barGroups: dailyCounts.asMap().entries.map((e) {
                        return BarChartGroupData(
                          x: e.key,
                          barRods: [
                            BarChartRodData(
                              toY: e.value.toDouble(),
                              color: Colors.blue,
                              width: 16,
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrdersByStatusPieChart() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pedidos por Estado',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 250,
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('orders').snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final orders = snapshot.data!.docs;
                  // Only 4 statuses: Pending, In Preparation, Ready for Dispatch, Delivered
                  const statusKeys = [
                    'Pending',
                    'In Preparation',
                    'Ready for Dispatch',
                    'Delivered',
                  ];
                  final statusCounts = <String, int>{
                    'Pending': 0,
                    'In Preparation': 0,
                    'Ready for Dispatch': 0,
                    'Delivered': 0,
                  };

                  String mapToCanonicalStatus(String? raw) {
                    final s = (raw ?? 'Pending').toLowerCase().trim();
                    if (s == 'pending' || s == 'received') return 'Pending';
                    if (s == 'in preparation' || s == 'inpreparation' || s == 'preparing') return 'In Preparation';
                    if (s == 'ready for dispatch' || s == 'readyfordispatch' || s == 'ready' || s == 'shipped') return 'Ready for Dispatch';
                    if (s == 'delivered') return 'Delivered';
                    return 'Pending';
                  }

                  for (var doc in orders) {
                    final raw = (doc.data() as Map)['status'] as String?;
                    final canonical = mapToCanonicalStatus(raw);
                    statusCounts[canonical] = (statusCounts[canonical] ?? 0) + 1;
                  }

                  final total = statusCounts.values.fold<int>(0, (a, b) => a + b);
                  if (total == 0) {
                    return _buildEmptyState(
                      Icons.pie_chart_outline,
                      'No hay datos disponibles',
                    );
                  }

                  final colors = [
                    Colors.orange,
                    Colors.blue,
                    Colors.green,
                    Colors.purple,
                  ];

                  return Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: PieChart(
                          PieChartData(
                            sections: statusKeys.asMap().entries.map((entry) {
                              final key = entry.value;
                              final value = statusCounts[key] ?? 0;
                              final color = colors[entry.key];
                              return PieChartSectionData(
                                value: value.toDouble(),
                                color: color,
                                title: '$value',
                                radius: 60,
                                titleStyle: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              );
                            }).toList(),
                            sectionsSpace: 2,
                            centerSpaceRadius: 40,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: statusKeys.asMap().entries.map((entry) {
                            final idx = entry.key;
                            final key = entry.value;
                            final value = statusCounts[key] ?? 0;
                            final color = colors[idx];
                            final label = key;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                children: [
                                  Container(
                                    width: 16,
                                    height: 16,
                                    decoration: BoxDecoration(
                                      color: color,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      label,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                  Text(
                                    '$value',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProvidersChart() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Proveedores Activos vs Inactivos',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('providers').snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final providers = snapshot.data!.docs;
                  
                  if (providers.isEmpty) {
                    return _buildEmptyState(
                      Icons.store_outlined,
                      'No hay proveedores registrados',
                    );
                  }
                  
                  int active = 0;
                  int inactive = 0;

                  for (var doc in providers) {
                    final data = doc.data() as Map;
                    if (data['isActive'] == true) {
                      active++;
                    } else {
                      inactive++;
                    }
                  }

                  return BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      maxY: (active > inactive ? active : inactive).toDouble() + 1,
                      barTouchData: BarTouchData(enabled: false),
                      titlesData: FlTitlesData(
                        show: true,
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              if (value == 0) return const Text('Activos');
                              if (value == 1) return const Text('Inactivos');
                              return const Text('');
                            },
                          ),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 40,
                            getTitlesWidget: (value, meta) {
                              return Text(
                                value.toInt().toString(),
                                style: const TextStyle(fontSize: 10),
                              );
                            },
                          ),
                        ),
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                      ),
                      gridData: FlGridData(show: true),
                      borderData: FlBorderData(show: true),
                      barGroups: [
                        BarChartGroupData(
                          x: 0,
                          barRods: [
                            BarChartRodData(
                              toY: active.toDouble(),
                              color: Colors.green,
                              width: 32,
                            ),
                          ],
                        ),
                        BarChartGroupData(
                          x: 1,
                          barRods: [
                            BarChartRodData(
                              toY: inactive.toDouble(),
                              color: Colors.red,
                              width: 32,
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductsChart() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Productos Disponibles vs No Disponibles',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('products').snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final products = snapshot.data!.docs;
                  
                  if (products.isEmpty) {
                    return _buildEmptyState(
                      Icons.inventory_2_outlined,
                      'No hay productos registrados',
                    );
                  }
                  
                  int available = 0;
                  int unavailable = 0;

                  for (var doc in products) {
                    final data = doc.data() as Map;
                    if (data['isAvailable'] == true) {
                      available++;
                    } else {
                      unavailable++;
                    }
                  }

                  return BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      maxY: (available > unavailable ? available : unavailable).toDouble() + 1,
                      barTouchData: BarTouchData(enabled: false),
                      titlesData: FlTitlesData(
                        show: true,
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              if (value == 0) return const Text('Disponibles');
                              if (value == 1) return const Text('No Disponibles');
                              return const Text('');
                            },
                          ),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 40,
                            getTitlesWidget: (value, meta) {
                              return Text(
                                value.toInt().toString(),
                                style: const TextStyle(fontSize: 10),
                              );
                            },
                          ),
                        ),
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                      ),
                      gridData: FlGridData(show: true),
                      borderData: FlBorderData(show: true),
                      barGroups: [
                        BarChartGroupData(
                          x: 0,
                          barRods: [
                            BarChartRodData(
                              toY: available.toDouble(),
                              color: Colors.blue,
                              width: 32,
                            ),
                          ],
                        ),
                        BarChartGroupData(
                          x: 1,
                          barRods: [
                            BarChartRodData(
                              toY: unavailable.toDouble(),
                              color: Colors.grey,
                              width: 32,
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRevenueChart() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ingresos por Día (Últimos 7 días)',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('orders')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return _buildEmptyState(
                      Icons.error_outline,
                      'Error al cargar datos',
                    );
                  }

                  if (!snapshot.hasData) {
                    return _buildEmptyState(
                      Icons.trending_up_outlined,
                      'No hay datos disponibles',
                    );
                  }

                  // Filter delivered orders (status: Delivered or delivered)
                  final allOrders = snapshot.data!.docs;
                  final orders = allOrders.where((doc) {
                    final data = doc.data() as Map;
                    final s = (data['status'] as String?)?.toLowerCase().trim();
                    return s == 'delivered';
                  }).toList();

                  final now = DateTime.now();
                  // Last 7 days: index 0 = 6 days ago, 6 = today
                  final dailyRevenue = List<double>.filled(7, 0.0);
                  final dateLabels = <int, String>{};
                  for (var i = 0; i < 7; i++) {
                    final d = now.subtract(Duration(days: 6 - i));
                    dateLabels[i] = '${d.day}/${d.month}';
                  }

                  for (var doc in orders) {
                    final data = doc.data() as Map;
                    final deliveredAt = (data['delivered_at'] as Timestamp?)?.toDate();
                    final createdAt = (data['created_at'] as Timestamp?)?.toDate() ?? (data['createdAt'] as Timestamp?)?.toDate();
                    final orderDate = deliveredAt ?? createdAt;
                    if (orderDate == null) continue;
                    final daysDiff = now.difference(orderDate).inDays;
                    if (daysDiff >= 0 && daysDiff <= 6) {
                      final amount = ((data['amount'] ?? data['total'] ?? 0.0) as num).toDouble();
                      dailyRevenue[6 - daysDiff] += amount;
                    }
                  }

                  final hasData = dailyRevenue.any((v) => v > 0);
                  if (!hasData) {
                    return _buildEmptyState(
                      Icons.trending_up_outlined,
                      'No hay ingresos en los últimos 7 días',
                    );
                  }

                  final maxValue = dailyRevenue.reduce((a, b) => a > b ? a : b);

                  return LineChart(
                    LineChartData(
                      gridData: FlGridData(show: true),
                      titlesData: FlTitlesData(
                        show: true,
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              final idx = value.toInt();
                              if (idx >= 0 && idx < 7 && dateLabels.containsKey(idx)) {
                                return Text(dateLabels[idx]!, style: const TextStyle(fontSize: 10));
                              }
                              return const Text('');
                            },
                          ),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 50,
                            getTitlesWidget: (value, meta) {
                              return Text(
                                '\$${value.toInt()}',
                                style: const TextStyle(fontSize: 10),
                              );
                            },
                          ),
                        ),
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                      ),
                      borderData: FlBorderData(show: true),
                      lineBarsData: [
                        LineChartBarData(
                          spots: dailyRevenue.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value)).toList(),
                          isCurved: true,
                          preventCurveOverShooting: true,
                          color: Colors.green,
                          barWidth: 3,
                          dotData: const FlDotData(show: true),
                          belowBarData: BarAreaData(show: true),
                        ),
                      ],
                      minY: 0,
                      maxY: maxValue + 100,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

}

