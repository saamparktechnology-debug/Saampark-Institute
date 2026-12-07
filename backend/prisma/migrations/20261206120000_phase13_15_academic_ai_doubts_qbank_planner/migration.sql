-- ============================================================================
-- Migration: 20261206120000_phase13_15_academic_ai_doubts_qbank_planner
-- Strictly additive migration preserving all existing data in Saampark LMS.
-- ============================================================================

-- 1. Additive columns on existing tables
ALTER TABLE `course_materials`
  ADD COLUMN `subjectId` CHAR(36) NULL,
  ADD COLUMN `category` ENUM('COURSE_NOTES', 'SUBJECT_NOTES', 'STUDY_MATERIALS', 'ASSIGNMENTS', 'PYQ', 'QUESTION_PAPERS', 'EXAM_PAPERS', 'ANSWER_KEYS', 'PRACTICE_SETS', 'IMPORTANT_DOCUMENTS', 'CIRCULARS') NOT NULL DEFAULT 'STUDY_MATERIALS';

ALTER TABLE `live_classes`
  ADD COLUMN `subjectId` CHAR(36) NULL,
  ADD COLUMN `batchLabel` VARCHAR(80) NULL,
  ADD COLUMN `recordingEnabled` BOOLEAN NOT NULL DEFAULT false;

ALTER TABLE `notifications`
  ADD COLUMN `category` VARCHAR(48) NOT NULL DEFAULT 'ACADEMIC',
  ADD COLUMN `priority` ENUM('LOW', 'NORMAL', 'HIGH', 'URGENT') NOT NULL DEFAULT 'NORMAL',
  ADD COLUMN `actionUrl` VARCHAR(255) NULL,
  ADD COLUMN `dismissedAt` DATETIME(3) NULL;

-- 2. New Academic Master Data tables (Subject -> Chapter -> Topic)
CREATE TABLE `subjects` (
  `id` CHAR(36) NOT NULL,
  `courseId` CHAR(36) NOT NULL,
  `name` VARCHAR(150) NOT NULL,
  `code` VARCHAR(32) NOT NULL,
  `description` TEXT NULL,
  `syllabus` TEXT NULL,
  `scope` ENUM('INSTITUTE', 'TEACHER') NOT NULL DEFAULT 'INSTITUTE',
  `isArchived` BOOLEAN NOT NULL DEFAULT false,
  `createdById` CHAR(36) NOT NULL,
  `createdAt` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `updatedAt` DATETIME(3) NOT NULL,
  UNIQUE INDEX `subjects_courseId_code_key`(`courseId`, `code`),
  INDEX `subjects_courseId_isArchived_idx`(`courseId`, `isArchived`),
  PRIMARY KEY (`id`),
  CONSTRAINT `subjects_courseId_fkey` FOREIGN KEY (`courseId`) REFERENCES `courses`(`id`) ON DELETE CASCADE ON UPDATE CASCADE
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE TABLE `chapters` (
  `id` CHAR(36) NOT NULL,
  `subjectId` CHAR(36) NOT NULL,
  `title` VARCHAR(200) NOT NULL,
  `description` TEXT NULL,
  `sortOrder` INTEGER NOT NULL DEFAULT 1,
  `scope` ENUM('INSTITUTE', 'TEACHER') NOT NULL DEFAULT 'TEACHER',
  `isArchived` BOOLEAN NOT NULL DEFAULT false,
  `createdById` CHAR(36) NOT NULL,
  `createdAt` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `updatedAt` DATETIME(3) NOT NULL,
  INDEX `chapters_subjectId_sortOrder_idx`(`subjectId`, `sortOrder`),
  PRIMARY KEY (`id`),
  CONSTRAINT `chapters_subjectId_fkey` FOREIGN KEY (`subjectId`) REFERENCES `subjects`(`id`) ON DELETE CASCADE ON UPDATE CASCADE
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE TABLE `topics` (
  `id` CHAR(36) NOT NULL,
  `chapterId` CHAR(36) NOT NULL,
  `title` VARCHAR(200) NOT NULL,
  `learningObjectives` TEXT NULL,
  `tagsJson` TEXT NULL,
  `scope` ENUM('INSTITUTE', 'TEACHER') NOT NULL DEFAULT 'TEACHER',
  `isArchived` BOOLEAN NOT NULL DEFAULT false,
  `createdById` CHAR(36) NOT NULL,
  `createdAt` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `updatedAt` DATETIME(3) NOT NULL,
  INDEX `topics_chapterId_idx`(`chapterId`),
  PRIMARY KEY (`id`),
  CONSTRAINT `topics_chapterId_fkey` FOREIGN KEY (`chapterId`) REFERENCES `chapters`(`id`) ON DELETE CASCADE ON UPDATE CASCADE
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- 3. All-Subject Question Bank
CREATE TABLE `question_bank_items` (
  `id` CHAR(36) NOT NULL,
  `courseId` CHAR(36) NOT NULL,
  `subjectId` CHAR(36) NULL,
  `chapterId` CHAR(36) NULL,
  `topicId` CHAR(36) NULL,
  `questionType` ENUM('MCQ', 'MULTI_SELECT', 'TRUE_FALSE', 'SHORT_ANSWER', 'LONG_ANSWER', 'FILL_IN_BLANKS', 'NUMERICAL') NOT NULL DEFAULT 'MCQ',
  `difficulty` ENUM('EASY', 'MEDIUM', 'HARD') NOT NULL DEFAULT 'MEDIUM',
  `prompt` TEXT NOT NULL,
  `optionsJson` LONGTEXT NULL,
  `correctAnswerJson` LONGTEXT NOT NULL,
  `explanation` TEXT NULL,
  `marks` DECIMAL(6, 2) NOT NULL DEFAULT 1.00,
  `negativeMarks` DECIMAL(6, 2) NOT NULL DEFAULT 0.00,
  `referenceMaterialId` CHAR(36) NULL,
  `tagsJson` TEXT NULL,
  `isLockedInExam` BOOLEAN NOT NULL DEFAULT false,
  `isArchived` BOOLEAN NOT NULL DEFAULT false,
  `createdById` CHAR(36) NOT NULL,
  `createdAt` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `updatedAt` DATETIME(3) NOT NULL,
  INDEX `question_bank_items_courseId_subjectId_difficulty_idx`(`courseId`, `subjectId`, `difficulty`),
  INDEX `question_bank_items_questionType_isArchived_idx`(`questionType`, `isArchived`),
  PRIMARY KEY (`id`),
  CONSTRAINT `question_bank_items_courseId_fkey` FOREIGN KEY (`courseId`) REFERENCES `courses`(`id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `question_bank_items_subjectId_fkey` FOREIGN KEY (`subjectId`) REFERENCES `subjects`(`id`) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT `question_bank_items_chapterId_fkey` FOREIGN KEY (`chapterId`) REFERENCES `chapters`(`id`) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT `question_bank_items_topicId_fkey` FOREIGN KEY (`topicId`) REFERENCES `topics`(`id`) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT `question_bank_items_createdById_fkey` FOREIGN KEY (`createdById`) REFERENCES `users`(`id`) ON DELETE RESTRICT ON UPDATE CASCADE
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- 4. Teacher Lesson Planner
CREATE TABLE `lesson_plans` (
  `id` CHAR(36) NOT NULL,
  `courseId` CHAR(36) NOT NULL,
  `subjectId` CHAR(36) NULL,
  `chapterId` CHAR(36) NULL,
  `topicId` CHAR(36) NULL,
  `courseLessonId` CHAR(36) NULL,
  `teacherId` CHAR(36) NOT NULL,
  `title` VARCHAR(200) NOT NULL,
  `description` TEXT NULL,
  `learningObjectives` TEXT NULL,
  `plannedDate` DATETIME(3) NOT NULL,
  `estimatedMinutes` INTEGER NOT NULL DEFAULT 60,
  `teachingMethod` VARCHAR(80) NOT NULL DEFAULT 'INTERACTIVE_LECTURE',
  `materialIdsJson` TEXT NULL,
  `assignmentId` CHAR(36) NULL,
  `status` ENUM('DRAFT', 'PLANNED', 'IN_PROGRESS', 'COMPLETED', 'RESCHEDULED') NOT NULL DEFAULT 'DRAFT',
  `createdAt` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `updatedAt` DATETIME(3) NOT NULL,
  INDEX `lesson_plans_teacherId_plannedDate_idx`(`teacherId`, `plannedDate`),
  INDEX `lesson_plans_courseId_status_idx`(`courseId`, `status`),
  PRIMARY KEY (`id`),
  CONSTRAINT `lesson_plans_courseId_fkey` FOREIGN KEY (`courseId`) REFERENCES `courses`(`id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `lesson_plans_subjectId_fkey` FOREIGN KEY (`subjectId`) REFERENCES `subjects`(`id`) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT `lesson_plans_chapterId_fkey` FOREIGN KEY (`chapterId`) REFERENCES `chapters`(`id`) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT `lesson_plans_topicId_fkey` FOREIGN KEY (`topicId`) REFERENCES `topics`(`id`) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT `lesson_plans_teacherId_fkey` FOREIGN KEY (`teacherId`) REFERENCES `users`(`id`) ON DELETE RESTRICT ON UPDATE CASCADE
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- 5. Structured Teacher Live Doubt Solving
CREATE TABLE `academic_doubts` (
  `id` CHAR(36) NOT NULL,
  `courseId` CHAR(36) NOT NULL,
  `subjectId` CHAR(36) NULL,
  `batchLabel` VARCHAR(80) NULL,
  `studentId` CHAR(36) NOT NULL,
  `assignedTeacherId` CHAR(36) NULL,
  `title` VARCHAR(200) NOT NULL,
  `questionText` TEXT NOT NULL,
  `attachmentKey` VARCHAR(500) NULL,
  `attachmentName` VARCHAR(255) NULL,
  `priority` ENUM('LOW', 'NORMAL', 'HIGH', 'URGENT') NOT NULL DEFAULT 'NORMAL',
  `status` ENUM('PENDING', 'ASSIGNED', 'IN_PROGRESS', 'ANSWERED', 'RESOLVED') NOT NULL DEFAULT 'PENDING',
  `answeredAt` DATETIME(3) NULL,
  `resolvedAt` DATETIME(3) NULL,
  `createdAt` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `updatedAt` DATETIME(3) NOT NULL,
  INDEX `academic_doubts_courseId_status_idx`(`courseId`, `status`),
  INDEX `academic_doubts_studentId_status_idx`(`studentId`, `status`),
  INDEX `academic_doubts_assignedTeacherId_status_idx`(`assignedTeacherId`, `status`),
  PRIMARY KEY (`id`),
  CONSTRAINT `academic_doubts_courseId_fkey` FOREIGN KEY (`courseId`) REFERENCES `courses`(`id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `academic_doubts_subjectId_fkey` FOREIGN KEY (`subjectId`) REFERENCES `subjects`(`id`) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT `academic_doubts_studentId_fkey` FOREIGN KEY (`studentId`) REFERENCES `users`(`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `academic_doubts_assignedTeacherId_fkey` FOREIGN KEY (`assignedTeacherId`) REFERENCES `users`(`id`) ON DELETE SET NULL ON UPDATE CASCADE
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE TABLE `academic_doubt_messages` (
  `id` CHAR(36) NOT NULL,
  `doubtId` CHAR(36) NOT NULL,
  `senderId` CHAR(36) NOT NULL,
  `message` TEXT NOT NULL,
  `attachmentKey` VARCHAR(500) NULL,
  `attachmentName` VARCHAR(255) NULL,
  `createdAt` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  INDEX `academic_doubt_messages_doubtId_createdAt_idx`(`doubtId`, `createdAt`),
  PRIMARY KEY (`id`),
  CONSTRAINT `academic_doubt_messages_doubtId_fkey` FOREIGN KEY (`doubtId`) REFERENCES `academic_doubts`(`id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `academic_doubt_messages_senderId_fkey` FOREIGN KEY (`senderId`) REFERENCES `users`(`id`) ON DELETE RESTRICT ON UPDATE CASCADE
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- 6. AI-Powered Doubt Solving Conversations
CREATE TABLE `ai_doubt_conversations` (
  `id` CHAR(36) NOT NULL,
  `studentId` CHAR(36) NOT NULL,
  `courseId` CHAR(36) NULL,
  `subjectId` CHAR(36) NULL,
  `title` VARCHAR(200) NOT NULL,
  `provider` VARCHAR(32) NOT NULL DEFAULT 'GEMINI',
  `totalTokens` INTEGER NOT NULL DEFAULT 0,
  `createdAt` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `updatedAt` DATETIME(3) NOT NULL,
  INDEX `ai_doubt_conversations_studentId_updatedAt_idx`(`studentId`, `updatedAt`),
  PRIMARY KEY (`id`),
  CONSTRAINT `ai_doubt_conversations_studentId_fkey` FOREIGN KEY (`studentId`) REFERENCES `users`(`id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `ai_doubt_conversations_courseId_fkey` FOREIGN KEY (`courseId`) REFERENCES `courses`(`id`) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT `ai_doubt_conversations_subjectId_fkey` FOREIGN KEY (`subjectId`) REFERENCES `subjects`(`id`) ON DELETE SET NULL ON UPDATE CASCADE
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE TABLE `ai_doubt_messages` (
  `id` CHAR(36) NOT NULL,
  `conversationId` CHAR(36) NOT NULL,
  `role` VARCHAR(16) NOT NULL,
  `content` LONGTEXT NOT NULL,
  `attachmentName` VARCHAR(255) NULL,
  `attachmentMime` VARCHAR(120) NULL,
  `tokensUsed` INTEGER NOT NULL DEFAULT 0,
  `createdAt` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  INDEX `ai_doubt_messages_conversationId_createdAt_idx`(`conversationId`, `createdAt`),
  PRIMARY KEY (`id`),
  CONSTRAINT `ai_doubt_messages_conversationId_fkey` FOREIGN KEY (`conversationId`) REFERENCES `ai_doubt_conversations`(`id`) ON DELETE CASCADE ON UPDATE CASCADE
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- 7. Institute & Course Announcements
CREATE TABLE `announcements` (
  `id` CHAR(36) NOT NULL,
  `title` VARCHAR(200) NOT NULL,
  `body` TEXT NOT NULL,
  `scope` ENUM('GENERAL', 'COURSE', 'BATCH', 'SUBJECT') NOT NULL DEFAULT 'GENERAL',
  `courseId` CHAR(36) NULL,
  `subjectId` CHAR(36) NULL,
  `batchLabel` VARCHAR(80) NULL,
  `priority` ENUM('LOW', 'NORMAL', 'HIGH', 'URGENT') NOT NULL DEFAULT 'NORMAL',
  `publishAt` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `createdById` CHAR(36) NOT NULL,
  `createdAt` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `updatedAt` DATETIME(3) NOT NULL,
  INDEX `announcements_scope_publishAt_idx`(`scope`, `publishAt`),
  INDEX `announcements_courseId_publishAt_idx`(`courseId`, `publishAt`),
  PRIMARY KEY (`id`),
  CONSTRAINT `announcements_courseId_fkey` FOREIGN KEY (`courseId`) REFERENCES `courses`(`id`) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT `announcements_subjectId_fkey` FOREIGN KEY (`subjectId`) REFERENCES `subjects`(`id`) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT `announcements_createdById_fkey` FOREIGN KEY (`createdById`) REFERENCES `users`(`id`) ON DELETE RESTRICT ON UPDATE CASCADE
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- 8. Foreign keys for additive columns
ALTER TABLE `course_materials`
  ADD CONSTRAINT `course_materials_subjectId_fkey` FOREIGN KEY (`subjectId`) REFERENCES `subjects`(`id`) ON DELETE SET NULL ON UPDATE CASCADE;

ALTER TABLE `live_classes`
  ADD CONSTRAINT `live_classes_subjectId_fkey` FOREIGN KEY (`subjectId`) REFERENCES `subjects`(`id`) ON DELETE SET NULL ON UPDATE CASCADE;
