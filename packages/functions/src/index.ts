import { initializeApp } from 'firebase-admin/app';
import { setGlobalOptions } from 'firebase-functions/v2';
import { createSchedules, createTasksFunction } from '@enlt-bakusoku/functions';
import { schedules, taskCatalog, tasksBinding } from './v1/catalog.generated';

setGlobalOptions({ region: 'asia-northeast1' });
process.env.TZ = 'Asia/Tokyo';
initializeApp();

export const tasks = createTasksFunction(tasksBinding);

export const schedule = createSchedules(schedules, taskCatalog);
