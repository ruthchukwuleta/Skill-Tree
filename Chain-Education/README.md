# Educational Credential Platform Smart Contract

## Overview

A blockchain-based system for managing educational courses, student enrollments, achievement tracking, and verifiable digital certifications with instructor oversight. This smart contract provides a decentralized platform for educational institutions to offer courses, track student progress, and issue tamper-proof certificates.

## Features

### Core Functionality

- **Course Management**: Instructors can create and manage courses with customizable parameters including title, description, credits, difficulty level, prerequisites, and enrollment capacity.
- **Student Enrollment**: Students can enroll in active courses that meet prerequisite requirements, with automatic fee processing.
- **Progress Tracking**: Instructors can update student progress throughout the course lifecycle.
- **Achievement System**: Platform administrators can define achievements that students can earn based on performance.
- **Certificate Issuance**: Instructors can issue verifiable digital certificates to students who complete courses with passing scores.
- **Course Reviews**: Students can rate and review completed courses to provide feedback.

### Security Features

- Authorization checks for all sensitive operations
- Duplicate entry prevention
- Prerequisite validation
- Score range validation
- Certificate revocation capability
- System maintenance mode for administrative control

## Constants

### Error Codes

- `ERR-UNAUTHORIZED-ACCESS (u1000)`: User lacks required permissions
- `ERR-RESOURCE-NOT-FOUND (u1001)`: Requested resource does not exist
- `ERR-DUPLICATE-ENTRY-EXISTS (u1002)`: Attempting to create duplicate entry
- `ERR-INVALID-INPUT-DATA (u1003)`: Input validation failed
- `ERR-INSUFFICIENT-BALANCE (u1004)`: User lacks sufficient STX balance
- `ERR-COURSE-INACTIVE (u1005)`: Course is not currently active
- `ERR-PREREQUISITES-NOT-MET (u1006)`: Required prerequisite courses not completed
- `ERR-ACHIEVEMENT-DISABLED (u1007)`: Achievement is not currently active
- `ERR-SCORE-OUT-OF-RANGE (u1008)`: Score outside valid range
- `ERR-ENROLLMENT-CAPACITY-REACHED (u1009)`: Course at maximum capacity

### Platform Configuration

- `max-title-length`: 100 characters
- `max-description-length`: 500 characters
- `passing-score-threshold`: 60 points
- `max-score-value`: 100 points
- `default-enrollment-fee`: 1,000,000 micro-STX

## Data Structures

### Course Registry

Stores comprehensive course information including:
- Course metadata (title, description, difficulty)
- Instructor details
- Prerequisites list
- Enrollment capacity and current count
- Active status and timestamps

### Enrollment Records

Tracks individual student enrollments with:
- Enrollment timestamp
- Progress percentage
- Status (enrolled, in-progress, completed)
- Final score and completion date

### Achievement Definitions

Defines available achievements with:
- Title and description
- Category classification
- Point value
- Requirements description
- Active status

### Certificate Records

Maintains issued certificates including:
- Recipient and issuer information
- Associated course and achievement
- Grade and score
- Verification hash for authenticity
- Revocation status

### Student Profiles

Comprehensive student data:
- Total credits earned
- Achievement count and total points
- Academic level (calculated from points)
- Registration and activity timestamps
- Reputation score

### Instructor Profiles

Instructor credentials and statistics:
- Courses created count
- Students taught
- Average rating
- Verification status
- Expertise areas

## Public Functions

### Course Management

**create-course**
```clarity
(create-course (title (string-ascii 100))
               (description (string-ascii 500))
               (credits uint)
               (difficulty (string-ascii 20))
               (prereqs (list 10 uint))
               (capacity uint))
```
Creates a new course with the caller as instructor.

**update-course**
```clarity
(update-course (course-id uint)
               (new-title (string-ascii 100))
               (new-description (string-ascii 500))
               (active bool))
```
Updates existing course details. Requires instructor authorization.

### Student Operations

**enroll-in-course**
```clarity
(enroll-in-course (course-id uint))
```
Enrolls the caller in a course. Validates prerequisites, capacity, and processes enrollment fee.

**submit-review**
```clarity
(submit-review (course-id uint)
               (rating uint)
               (feedback (optional (string-ascii 300))))
```
Submits a rating (1-5) and optional feedback for a completed course.

### Instructor Operations

**update-progress**
```clarity
(update-progress (student principal)
                 (course-id uint)
                 (progress uint))
```
Updates a student's progress in a course. Progress range: 0-100.

**issue-certificate**
```clarity
(issue-certificate (student principal)
                   (course-id uint)
                   (score uint)
                   (grade (string-ascii 10)))
```
Issues a certificate to a student with passing score (minimum 60).

### Achievement System

**create-achievement**
```clarity
(create-achievement (title (string-ascii 100))
                    (description (string-ascii 500))
                    (category (string-ascii 50))
                    (points uint)
                    (requirements (string-ascii 300)))
```
Creates a new achievement type. Requires contract owner privileges.

**award-achievement**
```clarity
(award-achievement (student principal)
                   (achievement-id uint)
                   (score uint)
                   (notes (optional (string-ascii 200))))
```
Awards an achievement to a student. Updates student profile with points and level.

### Administrative Functions

**enable-maintenance / disable-maintenance**
```clarity
(enable-maintenance)
(disable-maintenance)
```
Toggle system maintenance mode. Restricts access during maintenance.

**update-enrollment-fee**
```clarity
(update-enrollment-fee (new-fee uint))
```
Updates the platform-wide enrollment fee.

**verify-instructor**
```clarity
(verify-instructor (instructor principal))
```
Marks an instructor as verified.

**revoke-certificate**
```clarity
(revoke-certificate (certificate-id uint))
```
Revokes a previously issued certificate.

## Read-Only Functions

- `get-course`: Retrieve course details
- `get-enrollment`: Query enrollment information
- `get-achievement`: Get achievement definition
- `get-student-achievement`: Check if student earned achievement
- `get-certificate`: Retrieve certificate details
- `get-student-profile`: View student profile
- `get-instructor-profile`: View instructor profile
- `get-course-review`: Read course review
- `get-platform-info`: Get platform statistics and configuration
- `verify-certificate`: Verify certificate authenticity and status

## Level System

Students progress through levels based on accumulated points:

- Level 1: 0-499 points
- Level 2: 500-1,999 points
- Level 3: 2,000-4,999 points
- Level 4: 5,000-9,999 points
- Level 5: 10,000+ points

## Usage Flow

1. **Instructor Setup**: Instructor creates a course with appropriate parameters
2. **Student Enrollment**: Student enrolls in course (validates prerequisites and processes fee)
3. **Progress Tracking**: Instructor updates student progress as course progresses
4. **Course Completion**: Student completes course materials
5. **Certificate Issuance**: Instructor issues certificate with grade and score
6. **Review Submission**: Student can submit rating and feedback
7. **Achievement Awards**: Contract owner or achievement creator awards achievements to deserving students

## Security Considerations

- All state-changing functions include appropriate authorization checks
- Input validation prevents malformed data
- Duplicate prevention ensures data integrity
- Certificate verification hash provides tamper detection
- Maintenance mode allows emergency platform shutdown
- Prerequisites ensure proper learning progression