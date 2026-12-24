import 'package:flutter/material.dart';

typedef VoidCallbackWithContext = void Function(BuildContext context);

class StartEndLocationSelector extends StatefulWidget {
  final TextEditingController startController;
  final TextEditingController endController;
  final VoidCallbackWithContext onStartTap;
  final VoidCallbackWithContext onEndTap;
  final VoidCallback? onSwap;
  final bool startError;
  final bool endError;
  final double iconSize;

  const StartEndLocationSelector({
    super.key,
    required this.startController,
    required this.endController,
    required this.onStartTap,
    required this.onEndTap,
    this.onSwap,
    this.iconSize = 12.0,
    this.startError = false,
    this.endError = false,
  });

  @override
  State<StartEndLocationSelector> createState() =>
      _StartEndLocationSelectorState();
}

class _StartEndLocationSelectorState extends State<StartEndLocationSelector> {
  void _onControllerChanged() => setState(() {});

  @override
  void initState() {
    super.initState();
    widget.startController.addListener(_onControllerChanged);
    widget.endController.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(covariant StartEndLocationSelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.startController != widget.startController) {
      oldWidget.startController.removeListener(_onControllerChanged);
      widget.startController.addListener(_onControllerChanged);
    }
    if (oldWidget.endController != widget.endController) {
      oldWidget.endController.removeListener(_onControllerChanged);
      widget.endController.addListener(_onControllerChanged);
    }
  }

  @override
  void dispose() {
    widget.startController.removeListener(_onControllerChanged);
    widget.endController.removeListener(_onControllerChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Start field with icon and label
                GestureDetector(
                  onTap: () => widget.onStartTap(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: widget.startError
                            ? Colors.red
                            : Colors.transparent,
                      ),
                    ),
                    child: Row(
                      children: [
                        // Start icon (filled circle)
                        Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            color: colorScheme.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Start label
                        Text(
                          'Start',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Vertical divider
                        Container(
                          width: 1,
                          height: 20,
                          color: Colors.grey.shade300,
                        ),
                        const SizedBox(width: 8),
                        // Location text
                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Text(
                              widget.startController.text.isEmpty
                                  ? 'Choose starting point'
                                  : widget.startController.text,
                              style: widget.startController.text.isEmpty
                                  ? TextStyle(
                                      color: colorScheme.onSurface.withOpacity(
                                        0.48,
                                      ),
                                      fontSize: 14,
                                    )
                                  : TextStyle(
                                      color: colorScheme.onSurface,
                                      fontSize: 14,
                                    ),
                              maxLines: 1,
                              overflow: TextOverflow.clip,
                              softWrap: false,
                            ),
                          ),
                        ),
                        const SizedBox(width: 32), // Space for swap button
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 8),

                // End field with icon and label
                GestureDetector(
                  onTap: () => widget.onEndTap(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: widget.endError
                            ? Colors.red
                            : Colors.transparent,
                      ),
                    ),
                    child: Row(
                      children: [
                        // End icon (outlined circle)
                        Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: colorScheme.primary,
                              width: 2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // End label
                        Text(
                          'End',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Vertical divider
                        Container(
                          width: 1,
                          height: 20,
                          color: Colors.grey.shade300,
                        ),
                        const SizedBox(width: 8),
                        // Location text
                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Text(
                              widget.endController.text.isEmpty
                                  ? 'Choose destination'
                                  : widget.endController.text,
                              style: widget.endController.text.isEmpty
                                  ? TextStyle(
                                      color: colorScheme.onSurface.withOpacity(
                                        0.48,
                                      ),
                                      fontSize: 14,
                                    )
                                  : TextStyle(
                                      color: colorScheme.onSurface,
                                      fontSize: 14,
                                    ),
                              maxLines: 1,
                              overflow: TextOverflow.clip,
                              softWrap: false,
                            ),
                          ),
                        ),
                        const SizedBox(width: 32), // Space for swap button
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // Swap button positioned at the center right
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              child: Center(
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.swap_vert),
                    iconSize: 16,
                    padding: EdgeInsets.zero,
                    tooltip: 'Swap start and destination',
                    onPressed: () {
                      final a = widget.startController.text;
                      final b = widget.endController.text;
                      widget.startController.text = b;
                      widget.endController.text = a;
                      setState(() {});
                      widget.onSwap?.call();
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
