import { connect, USE_EMULATOR } from '../../../shared/firebase.js';

export const { auth, backend } = connect('erp');
export { USE_EMULATOR };
