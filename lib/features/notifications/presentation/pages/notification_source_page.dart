import 'package:flutter/material.dart';

import '../../data/notification_listener_service.dart';

class NotificationSourcePage extends StatefulWidget {
  final NotificationListenerService listenerService;

  const NotificationSourcePage({super.key, required this.listenerService});

  @override
  State<NotificationSourcePage> createState() => _NotificationSourcePageState();
}

class _NotificationSourcePageState extends State<NotificationSourcePage> {
  late bool _isEnabled;
  late Set<String> _monitoredPackages;

  static const _availableSources = [
    _AppSource(
      packageName: 'com.eg.android.AlipayGphone',
      displayName: '支付宝',
      icon: '💳',
      description: '监听支付宝消费、转账通知',
    ),
    _AppSource(
      packageName: 'com.tencent.mm',
      displayName: '微信',
      icon: '💬',
      description: '监听微信支付、转账通知',
    ),
    _AppSource(
      packageName: 'com.icbc',
      displayName: '工商银行',
      icon: '🏦',
      description: '监听银行卡交易通知',
    ),
    _AppSource(
      packageName: 'com.ccb.smartapp',
      displayName: '建设银行',
      icon: '🏦',
      description: '监听银行卡交易通知',
    ),
    _AppSource(
      packageName: 'cmb.pb',
      displayName: '招商银行',
      icon: '🏦',
      description: '监听银行卡交易通知',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _isEnabled = widget.listenerService.isListening;
    _monitoredPackages = Set.from(widget.listenerService.monitoredPackages);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('通知源管理')),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text('启用通知监听'),
            subtitle: const Text('自动从支付通知中记录交易'),
            value: _isEnabled,
            onChanged: (value) async {
              if (value) {
                final granted = await widget.listenerService.requestPermission();
                if (granted) {
                  widget.listenerService.startListening();
                  setState(() => _isEnabled = true);
                }
              } else {
                widget.listenerService.stopListening();
                setState(() => _isEnabled = false);
              }
            },
          ),
          const Divider(),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              '监听的应用',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          ..._availableSources.map((source) => CheckboxListTile(
                title: Text('${source.icon} ${source.displayName}'),
                subtitle: Text(source.description),
                value: _monitoredPackages.contains(source.packageName),
                onChanged: _isEnabled
                    ? (value) {
                        setState(() {
                          if (value == true) {
                            _monitoredPackages.add(source.packageName);
                          } else {
                            _monitoredPackages.remove(source.packageName);
                          }
                          widget.listenerService
                              .setMonitoredPackages(_monitoredPackages);
                        });
                      }
                    : null,
              )),
          const Divider(),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '说明',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),
                Text(
                  '• 开启后，APP会自动读取支付通知并创建待审核的记录\n'
                  '• 所有自动记录的交易需要在审核页面确认\n'
                  '• 通知数据仅在本地处理，不会上传到云端\n'
                  '• 需要授予通知读取权限',
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AppSource {
  final String packageName;
  final String displayName;
  final String icon;
  final String description;

  const _AppSource({
    required this.packageName,
    required this.displayName,
    required this.icon,
    required this.description,
  });
}
