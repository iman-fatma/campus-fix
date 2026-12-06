import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../controllers/complaint_controller.dart';
import '../theme/app_fonts.dart';

class ReportComplaintScreen extends StatefulWidget {
  final String category;
  const ReportComplaintScreen({super.key, required this.category});

  @override
  State<ReportComplaintScreen> createState() => _ReportComplaintScreenState();
}

class _ReportComplaintScreenState extends State<ReportComplaintScreen> {
  late final ComplaintController c;

  @override
  void initState() {
    super.initState();
    c = Get.put(ComplaintController(widget.category));
  }

  @override
  void dispose() {
    Get.delete<ComplaintController>();
    super.dispose();
  }

  void _showImageSourceSheet() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () {
                Navigator.pop(context);
                c.pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () {
                Navigator.pop(context);
                c.pickImage(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Report an Issue',
          style: TextStyle(
            fontFamily: AppFonts.heading,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: SafeArea(
        child: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: c.formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Category (read-only chip)
                  Chip(
                    avatar: const Icon(Icons.category_outlined, size: 18),
                    label: Text(widget.category),
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: c.titleCtrl,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Title',
                      hintText: 'e.g. Fan not working in Lab 3',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || v.trim().length < 5)
                        ? 'Enter at least 5 characters'
                        : null,
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: c.descCtrl,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      hintText: 'Describe the problem in detail',
                      alignLabelWithHint: true,
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || v.trim().length < 15)
                        ? 'Please describe the issue (min 15 characters)'
                        : null,
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: c.detailCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Building / Room',
                      hintText: 'e.g. CS Block, Room 12',
                      prefixIcon: Icon(Icons.meeting_room_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Tell us where exactly this is'
                        : null,
                  ),
                  const SizedBox(height: 20),

                  // Priority
                  const Text(
                    'Priority',
                    style: TextStyle(
                      fontFamily: AppFonts.heading,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Obx(
                        () => Wrap(
                      spacing: 8,
                      children: ['Low', 'Medium', 'High'].map((p) {
                        return ChoiceChip(
                          label: Text(p),
                          selected: c.priority.value == p,
                          onSelected: (_) => c.priority.value = p,
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Photo
                  const Text(
                    'Photo (optional)',
                    style: TextStyle(
                      fontFamily: AppFonts.heading,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Obx(() {
                    final File? img = c.image.value;
                    if (img == null) {
                      return InkWell(
                        onTap: _showImageSourceSheet,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          height: 140,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            border: Border.all(color: theme.dividerColor),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_a_photo_outlined, size: 36),
                              SizedBox(height: 8),
                              Text('Tap to add a photo'),
                            ],
                          ),
                        ),
                      );
                    }
                    return Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            img,
                            height: 200,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: CircleAvatar(
                            backgroundColor: Colors.black54,
                            child: IconButton(
                              icon: const Icon(
                                Icons.close,
                                color: Colors.white,
                              ),
                              onPressed: c.removeImage,
                            ),
                          ),
                        ),
                      ],
                    );
                  }),
                  const SizedBox(height: 20),

                  // Location
                  const Text(
                    'Location',
                    style: TextStyle(
                      fontFamily: AppFonts.heading,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Obx(() {
                    final hasLocation = c.latitude.value != null;
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        border: Border.all(color: theme.dividerColor),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (hasLocation)
                            Row(
                              children: [
                                const Icon(
                                  Icons.location_on,
                                  color: Colors.green,
                                ),
                                const SizedBox(width: 8),
                                Expanded(child: Text(c.address.value)),
                              ],
                            )
                          else
                            const Text('No location attached yet'),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: c.isLocating.value
                                ? null
                                : c.fetchLocation,
                            icon: c.isLocating.value
                                ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                                : const Icon(Icons.my_location),
                            label: Text(
                              hasLocation
                                  ? 'Update location'
                                  : 'Get current location',
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 28),

                  // Submit
                  Obx(
                        () => SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton.icon(
                        onPressed: c.isSubmitting.value ? null : c.submit,
                        icon: c.isSubmitting.value
                            ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                            : const Icon(Icons.send_rounded),
                        label: Text(
                          c.isSubmitting.value
                              ? 'Submitting...'
                              : 'Submit Complaint',
                          style: const TextStyle(
                            fontFamily: AppFonts.heading,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}