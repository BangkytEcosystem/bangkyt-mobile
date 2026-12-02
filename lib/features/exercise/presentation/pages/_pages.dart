import 'package:bangkyt/core/themes/app_theme.dart';
import 'package:bangkyt/core/themes/base_colors.dart';
import 'package:bangkyt/core/themes/font_theme.dart';
import 'package:bangkyt/core/utils/angle_catalog.dart';
import 'package:bangkyt/core/widgets/_widgets.dart';
import 'package:bangkyt/features/exercise/domain/compensation_checker.dart';
import 'package:bangkyt/features/exercise/domain/pose_exercise.dart';
import 'package:bangkyt/features/exercise/domain/rep_counter.dart';
import 'package:bangkyt/features/exercise/presentation/cubit/session_cubit.dart';
import 'package:bangkyt/features/exercise/presentation/widgets/_widgets.dart';
import 'package:bangkyt/services/pose_detection_service.dart';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

part 'session_page.dart';
